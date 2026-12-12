"""Tests of scripts/release.py: the pending placeholders and the consistency of a release."""

import contextlib
import io
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import tests.test_release as test_release  # noqa: E402

CITATION = """cff-version: 1.2.0
message: "If you use this software, please cite it as below."
type: software
title: "Some project"
authors:
  - family-names: "Ferreira"
    given-names: "Juan David"
    # affiliation: "Somewhere"
license: GPL-3.0-or-later
version: "1.2.0"   # the latest release
date-released: "2026-12-10"
repository-code: "https://github.com/juniors90/diagonal"
"""

CHANGELOG = """# Changelog

## [Unreleased]

### Added
- Something new.

## [1.2.0] - 2026-12-10

### Added
- A feature.

## [1.1.0] - 2026-11-01
"""


def quiet(main, argv):
    """Run an entry point and return its status and its output."""
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        status = main(argv)
    return status, out.getvalue()


class ProjectTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.root = Path(self._tmp.name)

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    def ready_project(self):
        self.write("CITATION.cff", CITATION)
        self.write("CHANGELOG.md", CHANGELOG)
        self.write("README.md", "# Project\n")


class ScanTest(ProjectTest):
    def test_placeholders_and_markers_are_found_with_file_and_line(self):
        self.write("a/b.txt", "fine\nname: YOUR-FAMILY-NAME\nrepo: https://github.com/USER/REPOSITORY\n")
        self.write("c.py", "x = 1\n# TODO: later\n# FIXME and XXX\nCHANGEME = 1\n")
        placeholders, markers = test_release.scan(self.root)
        self.assertEqual(placeholders, [("a/b.txt", 2, "name: YOUR-FAMILY-NAME"),
                                        ("a/b.txt", 3, "repo: https://github.com/USER/REPOSITORY"),
                                        ("c.py", 4, "CHANGEME = 1")])
        self.assertEqual([(name, number) for name, number, _ in markers], [("c.py", 2), ("c.py", 3)])

    def test_generated_private_and_binary_files_are_skipped(self):
        for name in ("tex/notes.tex", "build/x.log", ".git/config", "gap/x.g", "notebook/x.ipynb", "LICENSE",
                     "scripts/release.py", "tests/test_release.py", "doc.pdf", "src/__pycache__/m.txt"):
            self.write(name, "YOUR-NAME TODO\n")
        (self.root / "blob.dat").write_bytes(b"\xff\xfe YOUR-NAME \x00")
        self.assertEqual(test_release.scan(self.root), ([], []))

    def test_a_documented_line_can_be_ignored(self):
        self.write("README.md", "The placeholder USER/REPOSITORY is replaced. <!-- release-check: ignore -->\n")
        self.assertEqual(test_release.scan(self.root), ([], []))

    def test_a_word_that_only_contains_a_marker_is_not_a_marker(self):
        self.write("a.txt", "TODOS and XXXL and the todo list\n")
        self.assertEqual(test_release.scan(self.root), ([], []))

    def test_todo_command_always_succeeds(self):
        self.write("a.txt", "YOUR-NAME\nTODO\n")
        status, output = quiet(test_release.main, ["todo", "--root", str(self.root)])
        self.assertEqual(status, 0)
        self.assertIn("Placeholders", output)
        self.assertIn("a.txt:1: YOUR-NAME", output)
        self.assertIn("a.txt:2: TODO", output)
        empty = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, str(empty))
        status, output = quiet(test_release.main, ["todo", "--root", str(empty)])
        self.assertEqual(status, 0)
        self.assertIn("nothing is pending", output)


class ParsingTest(unittest.TestCase):
    def test_citation_fields_ignore_quotes_comments_and_nested_keys(self):
        fields = test_release.citation_fields(CITATION)
        self.assertEqual(fields["version"], "1.2.0")
        self.assertEqual(fields["date-released"], "2026-12-10")
        self.assertEqual(fields["license"], "GPL-3.0-or-later")
        self.assertEqual(fields["authors"], "")
        self.assertNotIn("family-names", fields)
        self.assertNotIn("affiliation", fields)

    def test_released_sections_in_several_styles(self):
        text = "\n".join([
            "## [Unreleased]", "## [2.0.0-rc.1] - 2027-01-01", "## v1.5.0 (2026-12-12)", "## 1.4.2",
            "## [1.4.1] – 2026-10-10", "### Added", "# Changelog", "## Notes",
        ])
        self.assertEqual(test_release.released_versions(text), [
            ("2.0.0-rc.1", "2027-01-01"), ("1.5.0", "2026-12-12"), ("1.4.2", None), ("1.4.1", "2026-10-10")])


class CheckTest(ProjectTest):
    def test_a_ready_project_passes(self):
        self.ready_project()
        self.assertEqual(test_release.check(self.root), [])
        status, output = quiet(test_release.main, ["check", "--root", str(self.root)])
        self.assertEqual(status, 0)
        self.assertIn("release check passed", output)

    def test_placeholders_fail_the_check(self):
        self.ready_project()
        self.write("CITATION.cff", CITATION.replace("Ferreira", "YOUR-FAMILY-NAME"))
        problems = test_release.check(self.root)
        self.assertEqual(len(problems), 1)
        self.assertIn("CITATION.cff:", problems[0])
        self.assertIn("placeholder", problems[0])
        status, output = quiet(test_release.main, ["check", "--root", str(self.root)])
        self.assertEqual(status, 1)
        self.assertIn("release check FAILED (1 problem)", output)

    def test_version_and_date_must_agree_with_the_newest_section(self):
        self.ready_project()
        self.write("CITATION.cff", CITATION.replace('"1.2.0"', '"1.1.0"'))
        self.assertEqual(test_release.check(self.root),
                         ["CITATION.cff has version 1.1.0, but the newest section of CHANGELOG.md is 1.2.0"])
        self.write("CITATION.cff", CITATION.replace("2026-12-10", "2026-12-11"))
        (problem,) = test_release.check(self.root)
        self.assertIn("date-released 2026-12-11", problem)
        self.assertIn("dated 2026-12-10", problem)

    def test_a_section_without_date_only_checks_the_version(self):
        self.ready_project()
        self.write("CHANGELOG.md", "## [Unreleased]\n\n## 1.2.0\n")
        self.assertEqual(test_release.check(self.root), [])

    def test_the_changelog_is_required_and_needs_both_kinds_of_sections(self):
        self.write("CITATION.cff", CITATION)
        self.assertEqual(test_release.check(self.root), ["CHANGELOG.md is missing"])
        self.write("CHANGELOG.md", "## [1.2.0] - 2026-12-10\n")
        (problem,) = test_release.check(self.root)
        self.assertIn("no '## [Unreleased]' section", problem)
        self.write("CHANGELOG.md", "## [Unreleased]\n\nnothing yet\n")
        (problem,) = test_release.check(self.root)
        self.assertIn("no released section was found", problem)

    def test_missing_citation_keys_are_reported(self):
        self.ready_project()
        self.write("CITATION.cff", CITATION.replace('repository-code: "https://github.com/juniors90/diagonal"\n', ""))
        (problem,) = test_release.check(self.root)
        self.assertEqual(problem, "CITATION.cff: the key 'repository-code' is missing or empty")
        (self.root / "CITATION.cff").unlink()
        self.assertEqual(test_release.check(self.root)[0], "CITATION.cff is missing")


class RepositoryTest(unittest.TestCase):
    def test_the_repository_has_no_placeholders(self):
        placeholders, _ = test_release.scan(ROOT)
        self.assertEqual(placeholders, [], "run `make todo`")

    def test_citation_metadata_is_complete(self):
        fields = test_release.citation_fields((ROOT / "CITATION.cff").read_text(encoding="utf-8"))
        for key in test_release.CITATION_KEYS:
            self.assertIn(key, fields)
        self.assertRegex(fields["version"], r"^\d+\.\d+\.\d+")
        self.assertRegex(fields["date-released"], r"^\d{4}-\d{2}-\d{2}$")
        self.assertRegex(fields["repository-code"], r"^https://github\.com/[^/]+/[^/]+$")

    @unittest.skipUnless(shutil.which("make"), "make is not installed")
    def test_make_targets_call_the_script(self):
        env = {key: value for key, value in os.environ.items()
               if key not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL", "MAKEOVERRIDES")}
        for target, command in (("todo", "todo"), ("release-check", "check")):
            with self.subTest(target=target):
                done = subprocess.run(["make", "-n", "USE_DOCKER=0", target], cwd=str(ROOT), capture_output=True,
                                      text=True, env=env)
                self.assertIn("python3 scripts/release.py " + command, done.stdout)


if __name__ == "__main__":
    unittest.main()