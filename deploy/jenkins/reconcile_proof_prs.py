"""Preview historical competing proof PRs, or apply a reviewed JSONL preview on the controller."""

import argparse
import hashlib
import json
import re
import sqlite3
from collections import defaultdict
from contextlib import closing, nullcontext
from functools import lru_cache
from itertools import islice
from pathlib import Path
from urllib.error import HTTPError

from github_app import GitHubApp
from github_revision import REPO, SHA, pull_request
from merge_proofs import git_blob, revision_tree
from proof_siblings import Publication, reconcile_one, siblings, writer_lock
from verdict_manifest import PROOF_MODULE, module_path


def publications(db, base, app):
    """Index only verified snapshot sources whose regular-file blob is still on main."""
    revision = app.request("GET", f"{REPO}/git/ref/heads/main")["object"]["sha"]
    tree = revision_tree(app, revision)
    verified = json.loads((base / "verified-imports.json").read_bytes())
    gaps = json.loads((base / "research/gaps.json").read_bytes())["gaps"]
    for problem in json.loads((base / "research/problems.json").read_bytes()).values():
        gaps.extend(problem["gaps"])
    by_gap = {gap["id"]: gap["module"] for gap in gaps
              if gap["file"] == "lean/" + module_path(gap["module"])}
    owners = defaultdict(set)
    for gap, module in by_gap.items():
        owners[module].add(gap)

    wins = defaultdict(set)
    records = db.execute("""SELECT o.payload FROM proof_merges m
        JOIN desk_runs r ON r.job_id=m.job_id
        JOIN desk_outbox o ON o.run=r.run_id AND o.attempt=1
        WHERE m.state='merged' AND o.delivered=1
          AND json_extract(o.payload,'$.verdict')='ACCEPTED'
          AND coalesce(json_extract(o.payload,'$.kind'),'prove')='prove'
          AND json_extract(o.payload,'$.run_id')=r.run_id""")
    for payload, in records:
        record = json.loads(payload)
        gap = record["lemma_id"]
        module = record.get("module") or by_gap.get(gap, "")
        if module != by_gap.get(gap) and not re.fullmatch(r"Conjectures\.Cuts\.Task[0-9a-f]{24}", module):
            continue
        digest = verified.get(module)
        if digest and any(item["module"] == module and item["sha256"] == digest
                          for item in (record.get("manifest") or {}).get("rests_on", [])):
            owners[module].add(gap)
            wins[module].add(record["run_id"])

    result = {}
    for module, gaps in owners.items():
        if len(gaps) != 1 or module not in verified or not PROOF_MODULE.fullmatch(module):
            continue
        path = "lean/" + module_path(module)
        source = base / path
        entry = tree.get(path, {})
        if (entry.get("mode") != "100644" or entry.get("type") != "blob" or source.is_symlink()
                or not source.is_file() or source.stat().st_size > 2 * 1024 * 1024):
            continue
        content = source.read_bytes()
        blob = git_blob(content)
        if hashlib.sha256(content).hexdigest() == verified[module] and blob == entry["sha"]:
            gap, = gaps
            result[path] = [Publication(gap, run, path, blob, revision) for run in sorted(wins[module] or {0})]
    return result


def open_heads(app, after):
    page = 1
    while True:
        batch = app.request("GET", f"{REPO}/pulls?state=open&base=main&sort=created&direction=asc&per_page=100&page={page}")
        for item in batch:
            if item["number"] > after:
                yield {"pr": item["number"], "head": item["head"]["sha"]}
        if len(batch) < 100:
            return
        page += 1


def read_plan(path, after):
    seen = set()
    with path.open(encoding="utf-8") as stream:
        for line in stream:
            row = json.loads(line)
            if row["result"] != "would close":
                continue
            number = row["pr"]
            if type(number) is not int or number <= 0 or number in seen or not SHA.fullmatch(row["head"]):
                raise ValueError("Invalid or duplicated candidate in preview")
            seen.add(number)
            if number > after:
                yield row


def registered_siblings(url, secret, publication):
    after = 0
    found = {}
    while True:
        page = siblings(url, secret, publication, after)
        for row in page:
            if row["cursor"] <= after:
                raise ValueError("Desk returned an invalid sibling cursor")
            after = row["cursor"]
            found[row["pr"], row["head"], row["handle"].casefold()] = row
        if len(page) < 20:
            return found


def examine(app, index, lookup, row, *, apply):
    number, head = row["pr"], row["head"]
    output = {"pr": number, "head": head}
    try:
        pr = pull_request(app, number)
    except HTTPError as error:
        if error.code in (404, 410):
            return output | {"result": "unavailable"}
        raise
    if pr["state"] != "open" or pr["head"]["sha"] != head:
        return output | {"result": "closed or changed"}
    if pr["draft"] or pr["changed_files"] != 1 or pr["base"]["ref"] != "main":
        return output | {"result": "skip: draft, other base or multiple files"}
    files = app.request("GET", f"{REPO}/pulls/{number}/files?per_page=2")
    if len(files) != 1 or files[0]["status"] != "added":
        return output | {"result": "skip: not a single addition"}
    path = files[0]["filename"]
    output["path"] = path
    if not path.startswith("lean/") or not path.endswith(".lean"):
        return output | {"result": "skip: not a Lean proof"}
    if path not in index:
        return output | {"result": "review: no verified publication at this path"}
    entries = index[path]
    handle = pr["user"]["login"]
    key = number, head, handle.casefold()
    publication, sibling = entries[0], None
    for candidate in entries:
        if candidate.run:
            sibling = lookup(candidate).get(key)
            if sibling:
                publication = candidate
                break
    identical = files[0]["sha"] == publication.blob
    if identical:
        evidence = "identical verified file"
        if sibling is None:
            sibling = {"pr": number, "head": head, "handle": handle, "checking": False, "accepted": False}
    elif sibling:
        evidence = "registered frozen proposition"
    else:
        return output | {"result": "review: no matching registered submission"}
    output.update(gap=publication.gap, run=publication.run, blob=publication.blob, evidence=evidence)
    if sibling["accepted"]:
        output["verdict"] = "ACCEPTED"
    if apply and any(row.get(field) != output[field] for field in ("path", "gap", "run", "blob", "evidence")):
        return output | {"result": "review: publication or evidence changed since preview"}
    result = reconcile_one(app, publication, sibling, apply=apply, require_identical=identical)
    return output | {"result": result}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--store", type=Path, required=True)
    parser.add_argument("--private-key", required=True)
    parser.add_argument("--desk-url", required=True)
    parser.add_argument("--desk-secret-file", type=Path, required=True)
    parser.add_argument("--after-pr", type=int, default=0, help="skip PR numbers up to and including this one")
    parser.add_argument("--limit", type=int, default=25, help="maximum input PRs for this invocation (default 25)")
    parser.add_argument("--apply-plan", type=Path, help="only act on reviewed 'would close' rows from this JSONL file")
    args = parser.parse_args()
    if args.after_pr < 0 or args.limit < 1:
        parser.error("expected --after-pr >= 0 and --limit >= 1")
    apply = args.apply_plan is not None
    app = GitHubApp(args.private_key, request_interval=0.35,
                    permissions={"contents": "read", "pull_requests": "write" if apply else "read"})
    secret = args.desk_secret_file.read_bytes().strip()
    with closing(sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True, timeout=15)) as db:
        index = publications(db, (args.store / "current").resolve(strict=True), app)
    inputs = read_plan(args.apply_plan, args.after_pr) if apply else open_heads(app, args.after_pr)
    batch = list(islice(inputs, args.limit))

    # A preview can reuse Desk pages. Each write must consult the current Desk state.
    @lru_cache(maxsize=0 if apply else 64)
    def lookup(publication):
        return registered_siblings(args.desk_url, secret, publication)

    for row in batch:
        with writer_lock(args.database.resolve().parent) if apply else nullcontext():
            print(json.dumps(examine(app, index, lookup, row, apply=apply)), flush=True)


if __name__ == "__main__":
    main()
