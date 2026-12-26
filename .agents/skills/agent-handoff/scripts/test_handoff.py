"""Offline tests for handoff.py."""
import contextlib
import io
import os
import sys
import tempfile
import unittest
import unittest.mock
import warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import handoff  # noqa: E402


class Show(unittest.TestCase):
    def test_prints_the_log_and_closes_the_file(self):
        with tempfile.TemporaryDirectory() as d:
            log = handoff.Log(os.path.join(d, "task.md"))
            log.title = "Việc đang làm"
            log.save()
            out = io.StringIO()
            with unittest.mock.patch.object(handoff, "live_state", return_value=["branch here : x"]), \
                    warnings.catch_warnings(record=True) as caught, contextlib.redirect_stdout(out):
                warnings.simplefilter("always")
                handoff.show(log)
        self.assertEqual([str(w.message) for w in caught if w.category is ResourceWarning], [])
        self.assertIn("# Việc đang làm", out.getvalue())
        self.assertIn("branch here : x", out.getvalue())


if __name__ == "__main__":
    unittest.main()
