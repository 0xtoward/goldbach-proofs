import os
import sqlite3
import tempfile
import unittest
from contextlib import closing
from pathlib import Path
from unittest.mock import Mock, patch

from proof_siblings import Publication, REPO, drain_page, enqueue, initialize, reconcile_one


class SiblingTests(unittest.TestCase):
    def setUp(self):
        self.pub = Publication("L-proof", 31, "lean/Conjectures/T/A.lean", "b"*40, "c"*40)
        self.sibling = {"pr": 7, "head": "d"*40, "handle": "alice", "accepted": 0, "checking": 0}
        self.pr = {"state": "open", "draft": False, "changed_files": 1, "head": {"sha": "d"*40},
                   "user": {"login": "Alice"}, "base": {"ref": "main", "repo": {"full_name": REPO[7:]}}}
        self.files = [{"filename": self.pub.path, "status": "added", "sha": "a"*40}]
        self.main = {"type": "file", "sha": self.pub.blob}
        self.app = Mock()

    def run_case(self, responses, apply=True, **updates):
        self.app.request.side_effect = responses
        return reconcile_one(self.app, self.pub, self.sibling | updates, apply=apply)

    def test_preview_and_distinct_accepted_proof(self):
        self.assertEqual(self.run_case([self.pr, self.files, self.main], apply=False), "would close")
        self.assertIn("distinct accepted", self.run_case([self.pr, self.files], accepted=1))
        self.assertTrue(all(c.args[0] == "GET" for c in self.app.request.call_args_list))

    def test_fork_head_changes_and_reverts_do_not_close(self):
        self.assertNotEqual(self.run_case([self.pr, self.files, dict(self.main, sha="f"*40)]), "closed")
        self.assertNotEqual(self.run_case([self.pr, self.files, self.main,
                                           dict(self.pr, head={"sha": "e"*40})]), "closed")
        self.assertTrue(all(c.args[0] == "GET" for c in self.app.request.call_args_list))

    def test_retry_after_comment_closes_without_duplicate_reply(self):
        marker = f"<!-- goldbach-superseded:31:{self.sibling['head']} -->"
        comment = {"user": {"login": "goldbach-proof-ci[bot]"}, "body": marker}
        result = self.run_case([self.pr, self.files, self.main, self.pr, [comment], self.pr, self.main, {}])
        self.assertEqual(result, "closed")
        self.assertEqual([c.args[0] for c in self.app.request.call_args_list if c.args[0] != "GET"], ["PATCH"])

    @unittest.skipUnless(os.name == "posix", "production file lock uses flock")
    def test_page_retry_resumes_after_last_completed_candidate(self):
        page = [dict(self.sibling, cursor=i) for i in (2, 3)]
        with closing(sqlite3.connect(":memory:")) as db, tempfile.TemporaryDirectory() as folder:
            initialize(db)
            enqueue(db, 1, self.pub)
            with patch("proof_siblings.siblings", return_value=page), patch(
                    "proof_siblings.reconcile_one", side_effect=["closed", TimeoutError()]):
                drain_page(db, self.app, "https://desk", b"secret", Path(folder))
            self.assertEqual(db.execute("SELECT after_id FROM proof_sibling_queue").fetchone(), (2,))
            db.execute("UPDATE proof_sibling_queue SET retry_at=0")
            with patch("proof_siblings.siblings", return_value=page[1:]) as fetch, patch(
                    "proof_siblings.reconcile_one", return_value="checking"):
                drain_page(db, self.app, "https://desk", b"secret", Path(folder))
            self.assertEqual(fetch.call_args.args[-1], 2)
            self.assertEqual(db.execute("SELECT after_id FROM proof_sibling_queue").fetchone(), (0,))
