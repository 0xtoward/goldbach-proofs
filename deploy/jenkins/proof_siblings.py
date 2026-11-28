"""Reconcile public prove PRs against a publication confirmed by the merge worker."""

import argparse
import json
import logging
import sqlite3
import time
from contextlib import closing, contextmanager
from dataclasses import asdict, dataclass
from pathlib import Path
from urllib.error import HTTPError, URLError

from desk_verdict import signed_request
from github_app import GitHubApp, RateLimited
from github_revision import REPO, pull_request


@dataclass(frozen=True)
class Publication:
    gap: str
    run: int
    path: str
    blob: str
    revision: str


def initialize(db):
    db.execute("""CREATE TABLE IF NOT EXISTS proof_sibling_queue (
        job_id INTEGER PRIMARY KEY, publication TEXT NOT NULL, after_id INTEGER DEFAULT 0,
        revisit INTEGER DEFAULT 0, retry_at INTEGER DEFAULT 0)""")


def enqueue(db, job_id, publication):
    db.execute("INSERT OR IGNORE INTO proof_sibling_queue(job_id,publication,retry_at) VALUES (?,?,?)",
               (job_id, json.dumps(asdict(publication)), int(time.time())))


@contextmanager
def writer_lock(directory):
    # Production controllers run Linux. The timer and the manual backfill share this lock.
    import fcntl
    with (directory / "proof-siblings.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def matches_pr(pr, sibling):
    return (pr["state"] == "open" and not pr["draft"] and pr["changed_files"] == 1
            and pr["base"]["ref"] == "main" and pr["base"]["repo"]["full_name"] == REPO.removeprefix("/repos/")
            and pr["head"]["sha"] == sibling["head"]
            and pr["user"]["login"].casefold() == sibling["handle"].casefold())


def published_on_main(app, publication):
    try:
        entry = app.request("GET", f"{REPO}/contents/{publication.path}?ref=main")
    except HTTPError as error:
        if error.code == 404:
            return False
        raise
    return entry.get("type") == "file" and entry.get("sha") == publication.blob


def comment_once(app, number, publication, head):
    marker = f"<!-- goldbach-superseded:{publication.run}:{head} -->"
    path = f"{REPO}/issues/{number}/comments"
    page = 1
    while True:
        comments = app.request("GET", f"{path}?per_page=100&page={page}")
        for comment in comments:
            if (comment["user"]["login"] == "goldbach-proof-ci[bot]"
                    and marker in (comment.get("body") or "")):
                return
        if len(comments) < 100:
            break
        page += 1
    link = f"https://github.com/{REPO.removeprefix('/repos/')}/blob/{publication.revision}/{publication.path}"
    app.request("POST", path, {"body": f"A verified proof of `{publication.gap}` has been "
                                       f"[published on main]({link}). Closing this competing "
                                       f"submission at `{head[:12]}`.\n\n{marker}"})


def reconcile_one(app, publication, sibling, *, apply):
    number = sibling["pr"]
    try:
        pr = pull_request(app, number)
    except HTTPError as error:
        if error.code in (404, 410):
            return "unavailable"
        raise
    if not matches_pr(pr, sibling):
        return "closed or changed"
    files = app.request("GET", f"{REPO}/pulls/{number}/files?per_page=2")
    if len(files) != 1 or files[0]["status"] != "added" or files[0]["filename"] != publication.path:
        return "review: file differs from registered path"
    identical = files[0]["sha"] == publication.blob
    if sibling["checking"]:
        return "checking"
    if sibling["accepted"] and not identical:
        return "review: distinct accepted proof"
    if not published_on_main(app, publication):
        return "review: publication changed on main"
    if not apply:
        return "would close"
    if not matches_pr(pull_request(app, number), sibling):
        return "closed or changed"
    comment_once(app, number, publication, sibling["head"])
    if not matches_pr(pull_request(app, number), sibling) or not published_on_main(app, publication):
        return "closed or changed"
    app.request("PATCH", f"{REPO}/pulls/{number}", {"state": "closed"})
    return "closed"


def siblings(url, secret, publication, after):
    body = {"gap": publication.gap, "run_id": publication.run, "after": after}
    result = signed_request(url.rstrip("/") + "/proof-siblings", secret, json.dumps(body).encode())
    return result["siblings"]


def drain_page(db, app, url, secret, directory):
    """Keep close failures and in-flight siblings retryable independently of proof merges."""
    now = int(time.time())
    with writer_lock(directory):
        row = db.execute("""SELECT job_id,publication,after_id,revisit FROM proof_sibling_queue
            WHERE retry_at<=? ORDER BY retry_at, job_id LIMIT 1""", (now,)).fetchone()
        if row is None:
            return False
        job_id, raw, after, revisit = row
        publication = Publication(**json.loads(raw))
        try:
            page = siblings(url, secret, publication, after)
            for sibling in page:
                result = reconcile_one(app, publication, sibling, apply=True)
                logging.info("Superseded-proof scan PR #%s: %s", sibling["pr"], result)
                revisit = revisit or result == "checking"
                after = sibling["cursor"]
                with db:
                    db.execute("UPDATE proof_sibling_queue SET after_id=?,revisit=? WHERE job_id=?",
                               (after, int(revisit), job_id))
        except (HTTPError, URLError, OSError, ValueError, KeyError, RuntimeError, RateLimited) as error:
            retry = getattr(error, "retry_at", now + 300)
            with db:
                db.execute("UPDATE proof_sibling_queue SET retry_at=? WHERE job_id=?", (retry, job_id))
            logging.warning("Deferred proof sibling scan for job %s: %s", job_id, error)
            return not isinstance(error, RateLimited)
        if len(page) < 20:
            with db:
                if revisit:
                    db.execute("UPDATE proof_sibling_queue SET after_id=0,revisit=0,retry_at=? WHERE job_id=?",
                               (now + 300, job_id))
                else:
                    db.execute("DELETE FROM proof_sibling_queue WHERE job_id=?", (job_id,))
        return True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--private-key", required=True)
    parser.add_argument("--desk-url", required=True)
    parser.add_argument("--desk-secret-file", type=Path, required=True)
    args = parser.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    app = GitHubApp(args.private_key, permissions={"contents": "read", "pull_requests": "write"},
                    request_interval=0.35)
    secret = args.desk_secret_file.read_bytes().strip()
    with closing(sqlite3.connect(args.database.resolve().as_uri() + "?mode=rw", uri=True, timeout=15)) as db:
        initialize(db)
        deadline = time.monotonic() + 45
        while time.monotonic() < deadline and drain_page(db, app, args.desk_url, secret, args.database.parent):
            pass


if __name__ == "__main__":
    main()
