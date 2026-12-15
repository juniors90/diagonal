"""Tests of the rich outputs (HTML tables of SQG_Table) in scripts/nbexec.py.

Tests that need GAP are skipped when no ``gap`` executable is available.
"""

import contextlib
import io
import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import nbexec  # noqa: E402

GAP = shutil.which("gap")

HTML = ['<table border="1" class="dataframe">\n', "</table>"]


def quiet(main, argv):
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        return main(argv)


def rich(plain, count=1):
    """The output that Jupyter stores for a table: HTML plus the plain-text version."""
    return {"output_type": "execute_result", "execution_count": count, "metadata": {},
            "data": {"text/html": HTML, "text/plain": plain.splitlines(keepends=True)}}


def definition(count=1):
    """The output that Jupyter stores for an assignment: only a text/plain value."""
    return {"output_type": "execute_result", "execution_count": count, "metadata": {"text/plain": ""},
            "data": {"text/plain": ["function( x ) ... end"]}}


def notebook(*cells):
    built = [{"cell_type": "code", "metadata": {}, "source": source, "execution_count": 1, "outputs": outputs}
             for source, outputs in cells]
    return {"cells": built, "nbformat": 4, "nbformat_minor": 2,
            "metadata": {"kernelspec": {"name": "gap", "display_name": "GAP", "language": "gap"},
                         "language_info": {"name": "gap"}}}


class OutputTextTest(unittest.TestCase):
    def test_a_stream_is_its_text(self):
        stream = {"output_type": "stream", "name": "stdout", "text": ["a\n", "b\n"]}
        self.assertEqual(nbexec.output_text(stream), "a\nb\n")

    def test_a_rich_output_counts_through_its_plain_text(self):
        self.assertEqual(nbexec.output_text(rich("x  y\n1  2")), "x  y\n1  2\n")

    def test_the_value_of_an_assignment_is_ignored(self):
        self.assertEqual(nbexec.output_text(definition()), "")

    def test_outputs_text_of_a_notebook(self):
        nb = notebook(("a;", [definition()]), ("b;", [rich("t")]))
        self.assertEqual(nbexec.outputs_text(nb), {0: "", 1: "t\n"})


@unittest.skipUnless(GAP, "GAP is not installed")
class RichOutputTest(unittest.TestCase):
    SOURCE = 'Print("a  b\\n1  2\\n");'
    PLAIN = "a  b\n1  2"

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)
        self.logs = str(self.tmp / "logs")

    def path(self, nb):
        path = self.tmp / "t.ipynb"
        path.write_text(json.dumps(nb), encoding="utf-8")
        return path

    def run_nbexec(self, path, *extra):
        return quiet(nbexec.main, [str(path), "--log-dir", self.logs, *extra])

    def outputs(self, path):
        return json.loads(path.read_text())["cells"][0]["outputs"]

    def test_a_rich_output_that_agrees_with_the_run_passes_the_check_and_is_kept(self):
        path = self.path(notebook((self.SOURCE, [rich(self.PLAIN)])))
        self.assertEqual(self.run_nbexec(path, "--check"), 0)
        self.assertEqual(self.run_nbexec(path), 0)
        (output,) = self.outputs(path)
        self.assertEqual(output["output_type"], "execute_result")
        self.assertEqual(output["data"]["text/html"], HTML)

    def test_the_execution_count_of_a_kept_output_follows_the_cell(self):
        path = self.path(notebook(("x := 1;;", []), (self.SOURCE, [rich(self.PLAIN, count=7)])))
        self.assertEqual(self.run_nbexec(path), 0)
        cell = json.loads(path.read_text())["cells"][1]
        self.assertEqual(cell["execution_count"], 2)
        self.assertEqual(cell["outputs"][0]["execution_count"], 2)

    def test_a_rich_output_that_disagrees_is_reported_and_then_replaced_by_the_text(self):
        path = self.path(notebook((self.SOURCE, [rich("old table")])))
        self.assertEqual(self.run_nbexec(path, "--check"), 1)
        self.assertEqual(self.run_nbexec(path), 0)
        (output,) = self.outputs(path)
        self.assertEqual(output["output_type"], "stream")
        self.assertEqual("".join(output["text"]), self.PLAIN + "\n")
        self.assertEqual(self.run_nbexec(path, "--check"), 0)

    def test_the_value_of_an_assignment_does_not_disturb_the_check(self):
        path = self.path(notebook(("f := function(x) return x; end;", [definition()])))
        self.assertEqual(self.run_nbexec(path, "--check"), 0)


if __name__ == "__main__":
    unittest.main()
