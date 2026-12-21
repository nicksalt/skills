import runpy
import unittest
from pathlib import Path
from unittest.mock import patch

watch = runpy.run_path(str(Path(__file__).resolve().parents[1] / "scripts" / "ado-pr-wait"))
pr = {"createdBy": {"id": "author"}, "status": "active", "mergeStatus": "succeeded",
      "repository": {"id": "repo"}, "lastMergeSourceCommit": {"commitId": "new-head"}}
green = [{"configuration": {"isBlocking": True}, "status": "approved"}]


class ThreadChecks(unittest.TestCase):
    def test_general_discussion_survives_push_and_green_build(self):
        threads = [
            {"id": 11, "status": "active", "comments": [{"commentType": "text",
             "author": {"id": "bot", "displayName": "Bot"}, "id": 1, "content": "Old finding"}]},
            {"id": 12, "status": "pending"},
            {"id": 13, "status": "fixed"},
            {"id": 14, "status": "active", "isDeleted": True},
        ]
        state = watch["summarize"](pr, green, threads)
        for mode in ("ready", "threads"):
            self.assertEqual(watch["verdict"](state, mode), (1, "unresolved threads: 11, 12"))
        self.assertEqual(watch["verdict"](state, "green")[0], 0)
        cleared = watch["summarize"](pr, green, threads[2:])
        self.assertEqual(watch["verdict"](cleared, "ready")[0], 0)

    def test_missing_or_partial_threads_cannot_clear_review(self):
        snapshot = watch["snapshot"]
        for response in (None, {}, {"count": 2, "value": []}):
            with patch.dict(snapshot.__globals__, az=lambda args: next(results)):
                results = iter([pr, green, response])
                with self.assertRaises(RuntimeError):
                    snapshot(1, "org", "project")
