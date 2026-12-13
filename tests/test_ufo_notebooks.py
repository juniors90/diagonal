"""Checks of the two ufo(7) notebooks that need no GAP: they are present, in sync with the stored outputs' shape, and clean."""

import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STEMS = ("nichols_dim_144_documented_sqg", "nichols_dim_144_documented_sqg_symbolic")


def load(stem):
    return json.loads((ROOT / "notebook" / (stem + ".ipynb")).read_text())


def code_of(notebook):
    return "\n".join("".join(cell["source"]) for cell in notebook["cells"] if cell["cell_type"] == "code")


class UfoNotebooksTest(unittest.TestCase):
    def test_the_notebooks_are_present_and_their_g_files_are_generated(self):
        names = {path.name for path in (ROOT / "notebook").glob("*.ipynb")}
        for stem in STEMS:
            self.assertIn(stem + ".ipynb", names)
            self.assertTrue((ROOT / "gap" / (stem + ".g")).is_file())
            notebook = load(stem)
            code = code_of(notebook)
            self.assertIn('GBNP.ConfigPrint("x1", "x2");', code, "the ufo(7) notebooks have two generators")
            for name in ("SQG_PowerProduct", "SQG_RootVectorsBy", "UfoShapovalov", "UfoFamily", "UfoRun"):
                self.assertIn(name, code)
            for cell in notebook["cells"]:
                if cell["cell_type"] == "code":
                    self.assertTrue("".join(cell["source"]).isascii(), "the code of the notebook is plain ASCII English")

    def test_the_symbolic_notebook_has_an_indeterminate_q12_and_the_other_has_not(self):
        symbolic = code_of(load(STEMS[1]))
        self.assertIn('q12  := Indeterminate(CF(12), "q12");;', symbolic)
        self.assertIn("SQG_NullspaceMat", symbolic, "the linear algebra over rational functions does not use the library functions")
        self.assertNotIn("Indeterminate(CF(12)", code_of(load(STEMS[0])), "the other notebook is the numerical one")

    def test_the_stored_outputs_have_no_failed_check(self):
        for stem in STEMS:
            lines = []
            for cell in load(stem)["cells"]:
                if cell["cell_type"] == "code":
                    for output in cell.get("outputs", []):
                        lines.extend("".join(output.get("text", "")).splitlines())
            passed = [line for line in lines if line.rstrip().endswith(": true")]
            failed = [line for line in lines if line.rstrip().endswith(": false")]
            self.assertEqual(failed, [], "no verification line of the stored outputs of %s is false" % stem)
            self.assertGreaterEqual(len(passed), 90, "the stored outputs of %s hold the verification lines" % stem)


if __name__ == "__main__":
    unittest.main()
