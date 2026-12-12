"""Tests of the git hooks (scripts/git-hooks) and of ``make hooks``.

Every test works in a temporary git repository, so that the repository of the project is never touched.
Tests are skipped when git (or sh, or make) is not available.
"""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOOKS = ROOT / "scripts" / "git-hooks"
sys.path.insert(0, str(ROOT / "scripts"))

import nb2g  # noqa: E402

GIT = shutil.which("git")
MAKE = shutil.which("make")
needs_git = unittest.skipUnless(GIT and shutil.which("sh"), "git and sh are required")

SINGLE_LINE = 'GBNP.ConfigPrint("x1", "x2");;'
WRAPPED = 'GBNP.ConfigPrint(\n    "x1", \n    "x2"\n);;'


def notebook_text(*sources, language="gap"):
    """Return the text of a minimal nbformat-4 notebook with one code cell per source."""
    cells = [{"cell_type": "markdown", "metadata": {}, "source": "# Title"}]
    cells += [{"cell_type": "code", "metadata": {}, "execution_count": None, "outputs": [], "source": s}
              for s in sources]
    notebook = {"nbformat": 4, "nbformat_minor": 5, "cells": cells,
                "metadata": {"kernelspec": {"name": "gapcito", "display_name": "GAP", "language": language}}}
    return json.dumps(notebook, indent=1) + "\n"


def gap_text(text, path="notebook/a.ipynb"):
    """Return the .g text that scripts/nb2g.py produces for a notebook text."""
    return nb2g.convert(json.loads(text), path)


class RepoTestCase(unittest.TestCase):
    """A temporary repository with the hooks of the project, and helpers to run git in it."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name)
        self.repo = self.base / "repo"
        self.repo.mkdir()
        self.env = {k: v for k, v in os.environ.items()
                    if not k.startswith("GIT_") and k not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL")}
        self.env.update(HOME=str(self.base), GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull,
                        GIT_AUTHOR_NAME="Tester", GIT_AUTHOR_EMAIL="tester@example.org",
                        GIT_COMMITTER_NAME="Tester", GIT_COMMITTER_EMAIL="tester@example.org")
        self.git("init", "-q")
        self.git("config", "commit.gpgsign", "false")
        (self.repo / "scripts").mkdir()
        shutil.copy2(ROOT / "scripts" / "nb2g.py", self.repo / "scripts" / "nb2g.py")
        shutil.copytree(HOOKS, self.repo / "scripts" / "git-hooks", ignore=shutil.ignore_patterns("__pycache__"))
        self.git("config", "core.hooksPath", "scripts/git-hooks")

    def run_cmd(self, args, cwd=None, extra_env=None, check=True):
        env = dict(self.env, **(extra_env or {}))
        result = subprocess.run(args, cwd=str(cwd or self.repo), env=env, stdin=subprocess.DEVNULL,
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True)
        if check and result.returncode != 0:
            self.fail("%s failed (%d):\n%s%s" % (" ".join(args), result.returncode, result.stdout, result.stderr))
        return result

    def git(self, *args, **kwargs):
        return self.run_cmd([GIT] + list(args), **kwargs)

    def write(self, name, text):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def committed(self, name, rev="HEAD"):
        return self.git("show", "%s:%s" % (rev, name)).stdout

    def changed_in_head(self):
        return sorted(self.git("diff-tree", "--no-commit-id", "--name-only", "-r", "--root", "HEAD").stdout.split())


@needs_git
class PreCommitTest(RepoTestCase):
    def test_the_first_commit_of_a_notebook_includes_its_gap_file(self):
        self.write("notebook/a.ipynb", notebook_text(SINGLE_LINE))
        self.git("add", "-A")
        result = self.git("commit", "-q", "-m", "first")
        self.assertIn("gap/a.g was regenerated from notebook/a.ipynb", result.stdout + result.stderr)
        self.assertEqual(self.changed_in_head(), ["gap/a.g", "notebook/a.ipynb", "scripts/git-hooks/pre-commit",
                                                  "scripts/git-hooks/pre-push", "scripts/nb2g.py"])
        self.assertEqual(self.committed("gap/a.g"), gap_text(notebook_text(SINGLE_LINE)))

    def test_editing_a_notebook_updates_its_gap_file_in_the_same_commit(self):
        self.write("notebook/a.ipynb", notebook_text(SINGLE_LINE))
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")

        # The situation of the failed CI run: the cell is rewritten over several lines.
        self.write("notebook/a.ipynb", notebook_text(WRAPPED))
        self.git("add", "notebook/a.ipynb")
        result = self.git("commit", "-q", "-m", "wrap the call")
        self.assertIn("regenerated", result.stdout + result.stderr)
        self.assertEqual(self.changed_in_head(), ["gap/a.g", "notebook/a.ipynb"])
        self.assertEqual(self.committed("gap/a.g"), gap_text(notebook_text(WRAPPED)))
        self.assertEqual((self.repo / "gap" / "a.g").read_text(encoding="utf-8"), gap_text(notebook_text(WRAPPED)))

    def test_the_committed_files_pass_the_check_of_ci(self):
        self.write("notebook/a.ipynb", notebook_text(SINGLE_LINE))
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")
        self.write("notebook/a.ipynb", notebook_text(WRAPPED, "Print(1);"))
        self.git("commit", "-q", "-a", "-m", "edit with commit -a")
        export = self.base / "export"
        export.mkdir()
        archive = subprocess.run([GIT, "archive", "HEAD"], cwd=str(self.repo), env=self.env, check=True,
                                 stdout=subprocess.PIPE).stdout
        subprocess.run(["tar", "-x", "-C", str(export)], input=archive, check=True)
        check = self.run_cmd([sys.executable, "scripts/nb2g.py", "notebook/a.ipynb", "-o", "gap/a.g", "--check"],
                             cwd=export)
        self.assertIn("up to date", check.stdout)

    def test_a_commit_that_needs_no_regeneration_is_silent(self):
        self.write("notebook/a.ipynb", notebook_text(SINGLE_LINE))
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")
        self.write("README.md", "text\n")
        self.git("add", "README.md")
        result = self.git("commit", "-q", "-m", "unrelated")
        self.assertEqual(result.stdout + result.stderr, "")
        self.assertEqual(self.changed_in_head(), ["README.md"])

    def test_a_stale_gap_file_is_repaired_by_the_next_commit(self):
        self.write("notebook/a.ipynb", notebook_text(SINGLE_LINE))
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")
        self.write("gap/a.g", "# edited by hand\n")
        self.write("README.md", "text\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "stale gap file")
        self.assertEqual(self.committed("gap/a.g"), gap_text(notebook_text(SINGLE_LINE)))

    def test_the_gap_file_follows_the_staged_notebook_not_the_working_copy(self):
        staged = notebook_text(SINGLE_LINE)
        self.write("notebook/a.ipynb", staged)
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")
        staged = notebook_text(SINGLE_LINE, "Print(1);")
        self.write("notebook/a.ipynb", staged)
        self.git("add", "notebook/a.ipynb")
        self.write("notebook/a.ipynb", notebook_text(WRAPPED))     # a later edit that is not staged
        self.git("commit", "-q", "-m", "partial")
        self.assertEqual(self.committed("gap/a.g"), gap_text(staged))
        self.assertEqual(self.committed("notebook/a.ipynb"), staged)
        self.assertIn(" M notebook/a.ipynb", self.git("status", "--porcelain").stdout)

    def test_every_notebook_of_the_repository_is_handled(self):
        self.write("notebook/a.ipynb", notebook_text(SINGLE_LINE))
        self.write("notebook/b c.ipynb", notebook_text("Print(2);"))
        self.write("notebook/sub/ignored.ipynb", notebook_text("Print(3);"))
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")
        files = self.git("ls-files").stdout.split("\n")
        self.assertIn("gap/a.g", files)
        self.assertIn("gap/b c.g", self.git("-c", "core.quotepath=off", "ls-files").stdout.split("\n"))
        self.assertNotIn("gap/ignored.g", files)

    def test_a_notebook_that_cannot_be_converted_cancels_the_commit(self):
        for bad in ("this is not json", notebook_text("x := 1;", language="python")):
            self.write("notebook/bad.ipynb", bad)
            self.git("add", "-A")
            result = self.git("commit", "-q", "-m", "bad", check=False)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("notebook/bad.ipynb could not be converted", result.stderr)
            self.assertNotEqual(self.git("rev-parse", "--verify", "-q", "HEAD", check=False).returncode, 0)

    def test_a_repository_without_notebooks_commits_normally(self):
        self.write("README.md", "text\n")
        self.git("add", "README.md")
        result = self.git("commit", "-q", "-m", "readme")
        self.assertEqual(result.stdout + result.stderr, "")
        self.assertEqual(self.changed_in_head(), ["README.md"])

    def test_commit_no_verify_skips_the_hook(self):
        self.write("notebook/a.ipynb", notebook_text(SINGLE_LINE))
        self.git("add", "notebook/a.ipynb")
        self.git("commit", "-q", "--no-verify", "-m", "skipped")
        self.assertEqual(self.changed_in_head(), ["notebook/a.ipynb"])


@needs_git
class PrePushTest(RepoTestCase):
    """The pushed commit is checked with `make test` in an export that contains only committed files."""

    def setUp(self):
        super().setUp()
        self.remote = self.base / "remote.git"
        self.git("init", "-q", "--bare", str(self.remote))
        self.git("remote", "add", "origin", str(self.remote))
        # A tiny Makefile stands for the real one: `test` passes only when ok.txt is committed.
        self.write("Makefile", "test:\n\t@test -f ok.txt\n\t@test -z \"$$GIT_DIR\"\n\t@echo the-checks-ran\n"
                               "other:\n\t@echo the-other-target-ran\n")
        self.write("README.md", "text\n")
        self.git("add", "-A")
        self.git("commit", "-q", "--no-verify", "-m", "without ok.txt")

    def remote_has_main(self):
        return self.git("--git-dir", str(self.remote), "rev-parse", "--verify", "-q", "refs/heads/main",
                        check=False).returncode == 0

    def push(self, *args, **kwargs):
        return self.git("push", "origin", "HEAD:refs/heads/main", *args, check=False, **kwargs)

    def test_a_failing_check_stops_the_push(self):
        result = self.push()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("the push was cancelled", result.stderr)
        self.assertFalse(self.remote_has_main())

    def test_uncommitted_files_cannot_hide_a_failure(self):
        self.write("ok.txt", "present in the working tree, but not committed\n")
        result = self.push()
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.remote_has_main())

    def test_a_passing_check_lets_the_push_through(self):
        self.write("ok.txt", "x\n")
        self.git("add", "ok.txt")
        self.git("commit", "-q", "--no-verify", "-m", "with ok.txt")
        result = self.push()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("the-checks-ran", result.stdout + result.stderr)
        self.assertIn("passed", result.stdout + result.stderr)
        self.assertTrue(self.remote_has_main())

    def test_the_pushed_commit_is_checked_not_the_checked_out_one(self):
        self.write("ok.txt", "x\n")
        self.git("add", "ok.txt")
        self.git("commit", "-q", "--no-verify", "-m", "with ok.txt")
        good = self.git("rev-parse", "HEAD").stdout.strip()
        self.git("checkout", "-q", "HEAD~1")                    # the working tree has no ok.txt
        self.assertEqual(self.git("push", "origin", "%s:refs/heads/main" % good, check=False).returncode, 0)
        self.assertTrue(self.remote_has_main())

    def test_no_verify_and_the_environment_variable_skip_the_check(self):
        self.assertEqual(self.push("--no-verify").returncode, 0)
        self.assertTrue(self.remote_has_main())
        self.git("--git-dir", str(self.remote), "update-ref", "-d", "refs/heads/main")
        self.assertFalse(self.remote_has_main())
        result = self.push(extra_env={"SKIP_PREPUSH": "1"})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(self.remote_has_main())

    def test_the_target_can_be_chosen(self):
        result = self.push(extra_env={"PREPUSH_TARGET": "other"})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("the-other-target-ran", result.stdout + result.stderr)

    def test_tags_and_deletions_are_not_checked(self):
        self.git("tag", "v1")
        self.assertEqual(self.git("push", "origin", "v1", check=False).returncode, 0)
        self.assertEqual(self.push("--no-verify").returncode, 0)
        self.assertEqual(self.git("push", "origin", ":refs/heads/main", check=False).returncode, 0)
        self.assertFalse(self.remote_has_main())


@needs_git
class InstallationTest(unittest.TestCase):
    def test_the_hooks_are_executable_with_unix_line_endings(self):
        hooks = sorted(p for p in HOOKS.iterdir() if p.is_file())
        self.assertEqual([p.name for p in hooks], ["pre-commit", "pre-push"])
        for hook in hooks:
            content = hook.read_bytes()
            self.assertTrue(content.startswith(b"#!/bin/sh\n"), hook.name)
            self.assertNotIn(b"\r", content, hook.name)
            self.assertTrue(os.access(hook, os.X_OK), "%s is not executable (run `make hooks`)" % hook.name)

    def test_the_hooks_are_committed_as_executable(self):
        listing = subprocess.run([GIT, "ls-files", "-s", "--", "scripts/git-hooks"], cwd=str(ROOT),
                                 stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, universal_newlines=True)
        if listing.returncode != 0 or not listing.stdout.strip():
            self.skipTest("the hooks are not tracked by a git repository here")
        for line in listing.stdout.splitlines():
            self.assertTrue(line.startswith("100755 "), "not committed as executable: " + line)

    @unittest.skipUnless(MAKE, "make is required")
    def test_make_hooks_and_make_unhooks(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            env = {k: v for k, v in os.environ.items()
                   if not k.startswith("GIT_") and k not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL")}
            env.update(GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull, HOME=tmp)
            for name in ("Makefile", "versions.env", "Dockerfile"):
                shutil.copy2(ROOT / name, repo / name)
            (repo / "scripts").mkdir()
            shutil.copytree(HOOKS, repo / "scripts" / "git-hooks", ignore=shutil.ignore_patterns("__pycache__"))
            for hook in (repo / "scripts" / "git-hooks").iterdir():
                hook.chmod(0o644)

            def run(*args):
                return subprocess.run(list(args), cwd=tmp, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                      stderr=subprocess.PIPE, universal_newlines=True)

            outside = run(MAKE, "-s", "hooks", "USE_DOCKER=0")
            self.assertNotEqual(outside.returncode, 0)
            self.assertIn("not a git repository", outside.stdout + outside.stderr)

            self.assertEqual(run(GIT, "init", "-q").returncode, 0)
            installed = run(MAKE, "-s", "hooks", "USE_DOCKER=0")
            self.assertEqual(installed.returncode, 0, installed.stderr)
            self.assertEqual(run(GIT, "config", "core.hooksPath").stdout.strip(), "scripts/git-hooks")
            for hook in (repo / "scripts" / "git-hooks").iterdir():
                self.assertTrue(os.access(hook, os.X_OK), hook.name)

            removed = run(MAKE, "-s", "unhooks", "USE_DOCKER=0")
            self.assertEqual(removed.returncode, 0, removed.stderr)
            self.assertEqual(run(GIT, "config", "core.hooksPath").stdout.strip(), "")
            self.assertEqual(run(MAKE, "-s", "unhooks", "USE_DOCKER=0").returncode, 0)    # idempotent


if __name__ == "__main__":
    unittest.main()
