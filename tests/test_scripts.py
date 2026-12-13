"""Unit tests of the project scripts (standard library only: ``python3 -m unittest discover -s tests``).

Tests that need GAP are skipped when no ``gap`` executable is available.
"""

import contextlib
import io
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import gaplib  # noqa: E402
import gaprun  # noqa: E402
import latest_versions as lv  # noqa: E402
import nbcheck  # noqa: E402
import nb2g  # noqa: E402
import nbexec  # noqa: E402
import texlog  # noqa: E402

GAP = shutil.which("gap")


def quiet(main, argv):
    """Run a script entry point without letting its messages clutter the test output."""
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        return main(argv)


def make_notebook(cells, language="gap"):
    """Return a minimal nbformat-4 notebook."""
    built = []
    for kind, source in cells:
        cell = {"cell_type": kind, "metadata": {}, "source": source}
        if kind == "code":
            cell.update({"execution_count": None, "outputs": []})
        built.append(cell)
    return {
        "cells": built,
        "metadata": {"kernelspec": {"name": "gap", "display_name": "GAP", "language": language},
                     "language_info": {"name": "gap"}},
        "nbformat": 4,
        "nbformat_minor": 2,
    }


NOTEBOOK = make_notebook([
    ("markdown", "# Title\n\nSome *text*."),
    ("code", 'x := 2 + 3;;\nPrint("x = 5: ", x = 5, "\\n");'),
    ("code", ""),
    ("code", ["Print(\"second: \", true, \"\\n\");"]),
])


class TemporaryDirectoryTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def write(self, name, text):
        path = self.tmp / name
        path.write_text(text, encoding="utf-8")
        return path


class Nb2gTest(TemporaryDirectoryTest):
    def test_code_cells_are_copied_verbatim_and_markdown_is_commented(self):
        text = nb2g.convert(NOTEBOOK, "notebook/t.ipynb")
        self.assertIn('x := 2 + 3;;\nPrint("x = 5: ", x = 5, "\\n");', text)
        self.assertIn("##  [cell 1, markdown]", text)
        self.assertIn("## # Title", text)
        self.assertIn("## Some *text*.", text)
        self.assertIn("# --- [cell 2, code] ---", text)
        self.assertNotIn("[cell 3,", text, "empty code cells are skipped")
        self.assertIn("Source notebook: notebook/t.ipynb", text)

    def test_output_is_deterministic_and_ends_with_one_newline(self):
        first = nb2g.convert(NOTEBOOK, "n.ipynb")
        second = nb2g.convert(json.loads(json.dumps(NOTEBOOK)), "n.ipynb")
        self.assertEqual(first, second)
        self.assertTrue(first.endswith("\n") and not first.endswith("\n\n"))

    def test_markdown_can_be_omitted(self):
        text = nb2g.convert(NOTEBOOK, "n.ipynb", include_markdown=False)
        self.assertNotIn("markdown", text.split("\n", 8)[-1])
        self.assertNotIn("Some *text*", text)

    def test_check_mode(self):
        notebook = self.write("t.ipynb", json.dumps(NOTEBOOK))
        target = self.tmp / "t.g"
        self.assertEqual(quiet(nb2g.main, [str(notebook), "-o", str(target), "--check"]), 1, "missing file is outdated")
        self.assertEqual(quiet(nb2g.main, [str(notebook), "-o", str(target)]), 0)
        self.assertEqual(quiet(nb2g.main, [str(notebook), "-o", str(target), "--check"]), 0)
        target.write_text(target.read_text() + "# edited\n")
        self.assertEqual(quiet(nb2g.main, [str(notebook), "-o", str(target), "--check"]), 1)

    def test_other_languages_are_rejected_unless_forced(self):
        python = make_notebook([("code", "print(1)")], language="python")
        path = self.write("p.ipynb", json.dumps(python))
        self.assertEqual(quiet(nb2g.main, [str(path)]), 2)
        self.assertEqual(quiet(nb2g.main, [str(path), "--force", "-o", str(self.tmp / "p.g")]), 0)


class GapLibTest(unittest.TestCase):
    def test_failure_patterns(self):
        self.assertTrue(gaplib.detect_failures("Error, boom called from\nfoo()"))
        self.assertTrue(gaplib.detect_failures("Syntax error: ; expected in x line 3"))
        self.assertTrue(gaplib.detect_failures("Unbound global variable"))
        self.assertFalse(gaplib.detect_failures("no error here\n  this is not an Error, honest\nall fine: true"))

    def test_check_counting(self):
        out = "a = b: true\n  nested check: true\nbad: false\nplain text\n"
        self.assertEqual(gaplib.count_checks(out), (2, 1))

    def test_unique_keeps_order(self):
        self.assertEqual(gaplib.unique(["b", "a", "b", "c", "a"]), ["b", "a", "c"])


@unittest.skipUnless(GAP, "GAP is not installed")
class GapIntegrationTest(TemporaryDirectoryTest):
    def test_successful_file(self):
        path = self.write("ok.g", 'Print("1 + 1 = 2: ", 1 + 1 = 2, "\\n");\n')
        result = gaplib.run_gap_file(GAP, path)
        self.assertTrue(result.ok, result.combined)
        self.assertEqual(gaplib.count_checks(result.stdout), (1, 0))

    def test_runtime_error_is_detected(self):
        path = self.write("boom.g", 'Error("boom");\nPrint("not reached: true\\n");\n')
        result = gaplib.run_gap_file(GAP, path)
        self.assertFalse(result.ok)

    def test_syntax_error_is_detected(self):
        path = self.write("syntax.g", "x := (1 + ;\nPrint(\"after: true\\n\");\n")
        result = gaplib.run_gap_file(GAP, path)
        self.assertFalse(result.ok, "GAP exits with status 0 after a syntax error; the output must be inspected")

    def test_gaprun_cli_reports_failures_and_missing_checks(self):
        good = self.write("good.g", 'Print("check: true\\n");\n')
        none = self.write("none.g", 'Print("no checks here\\n");\n')
        bad = self.write("bad.g", 'Error("boom");\n')
        logs = str(self.tmp / "logs")
        self.assertEqual(quiet(gaprun.main, ["--log-dir", logs, str(good)]), 0)
        self.assertEqual(quiet(gaprun.main, ["--log-dir", logs, str(none)]), 1)
        self.assertEqual(quiet(gaprun.main, ["--log-dir", logs, "--min-checks", "0", str(none)]), 0)
        self.assertEqual(quiet(gaprun.main, ["--log-dir", logs, str(bad)]), 1)
        self.assertEqual(quiet(gaprun.main, ["--log-dir", logs, str(self.tmp / "missing.g")]), 1)
        self.assertTrue((self.tmp / "logs" / "good.log").exists())

    def test_nbexec_stores_outputs_and_is_idempotent(self):
        path = self.write("t.ipynb", json.dumps(NOTEBOOK))
        logs = str(self.tmp / "logs")
        self.assertEqual(quiet(nbexec.main, [str(path), "--check", "--log-dir", logs]), 1, "outputs are still empty")
        self.assertEqual(quiet(nbexec.main, [str(path), "--log-dir", logs]), 0)
        first = path.read_text()
        notebook = json.loads(first)
        code = [c for c in notebook["cells"] if c["cell_type"] == "code"]
        self.assertEqual("".join(code[0]["outputs"][0]["text"]), "x = 5: true\n")
        self.assertEqual(code[1]["outputs"], [], "an empty cell has no output")
        self.assertEqual("".join(code[2]["outputs"][0]["text"]), "second: true\n")
        self.assertEqual([c["source"] for c in code], [c["source"] for c in NOTEBOOK["cells"] if c["cell_type"] == "code"],
                         "sources are never modified")
        self.assertRegex(notebook["metadata"]["language_info"]["version"], r"^\d+\.\d+")
        self.assertEqual(quiet(nbexec.main, [str(path), "--log-dir", logs]), 0)
        self.assertEqual(path.read_text(), first, "a second execution changes nothing")
        self.assertEqual(quiet(nbexec.main, [str(path), "--check", "--log-dir", logs]), 0)

    def test_nbexec_leaves_the_notebook_untouched_when_a_cell_fails(self):
        failing = make_notebook([("code", 'Print("a: true\\n");'), ("code", 'Error("boom");')])
        path = self.write("f.ipynb", json.dumps(failing))
        before = path.read_text()
        self.assertEqual(quiet(nbexec.main, [str(path), "--log-dir", str(self.tmp / "logs")]), 1)
        self.assertEqual(path.read_text(), before)


def executed(outputs_per_cell):
    """Return a notebook whose code cells carry the given outputs."""
    cells = []
    for outputs in outputs_per_cell:
        cells.append({"cell_type": "code", "metadata": {}, "source": "", "execution_count": 1, "outputs": outputs})
    return {"cells": cells, "metadata": {}, "nbformat": 4, "nbformat_minor": 2}


def stream(*chunks, name="stdout"):
    return [{"output_type": "stream", "name": name, "text": [chunk]} for chunk in chunks]


class NbCheckTest(TemporaryDirectoryTest):
    def test_clean_notebook(self):
        notebook = executed([stream("a = a: true\n"), stream("b: true\n", "c: false\n")])
        problems, passed, failed = nbcheck.analyse(notebook)
        self.assertEqual((problems, passed, failed), ([], 2, 1))

    def test_gap_error_reported_in_chunks_on_stderr_is_detected(self):
        # The GAP Jupyter kernel writes "Error, deliberate failure" to stderr in several chunks.
        notebook = executed([stream("ok: true\n"), stream("Error, ", "deliberate failure", "\n", name="stderr")])
        problems, _, _ = nbcheck.analyse(notebook)
        self.assertEqual(problems, ["cell 2: Error, deliberate failure"])

    def test_error_outputs_and_syntax_errors_are_detected(self):
        notebook = executed([[{"output_type": "error", "ename": "RuntimeError", "evalue": "boom", "traceback": []}],
                             stream("Syntax error: ; expected\n", name="stderr")])
        problems, _, _ = nbcheck.analyse(notebook)
        self.assertEqual(len(problems), 2)

    def test_cli(self):
        good = self.write("good.ipynb", json.dumps(executed([stream("x: true\n")])))
        none = self.write("none.ipynb", json.dumps(executed([stream("nothing\n")])))
        bad = self.write("bad.ipynb", json.dumps(executed([stream("Error, boom\n", name="stderr")])))
        self.assertEqual(quiet(nbcheck.main, [str(good)]), 0)
        self.assertEqual(quiet(nbcheck.main, [str(none)]), 1)
        self.assertEqual(quiet(nbcheck.main, ["--min-checks", "0", str(none)]), 0)
        self.assertEqual(quiet(nbcheck.main, [str(bad)]), 1)


class LatestVersionsTest(unittest.TestCase):
    ENV = ("# comment\n\nGAP_VERSION=4.16.1\nGAP_SHA256=" + "a" * 64 + "\n"
           "# another comment\nGBNP_VERSION=1.2.0\nGBNP_SHA256=" + "b" * 64 + "\n")

    def test_parse_and_render_preserve_comments_and_order(self):
        values = lv.parse_env(self.ENV)
        self.assertEqual(list(values), ["GAP_VERSION", "GAP_SHA256", "GBNP_VERSION", "GBNP_SHA256"])
        self.assertEqual(lv.render_env(self.ENV, values), self.ENV)
        changed = lv.render_env(self.ENV, {"GAP_VERSION": "4.17.0"})
        self.assertIn("GAP_VERSION=4.17.0", changed)
        self.assertIn("# another comment", changed)
        self.assertEqual(lv.parse_env(changed)["GBNP_VERSION"], "1.2.0")

    def test_render_rejects_unknown_keys(self):
        with self.assertRaises(lv.VersionLookupError):
            lv.render_env(self.ENV, {"UNKNOWN": "1"})

    def test_checksum_parsing(self):
        digest = "0123456789abcdef" * 4
        self.assertEqual(lv.parse_sha256(digest), digest)
        self.assertEqual(lv.parse_sha256(digest.upper() + "  gap-4.16.1.tar.gz\n"), digest)
        with self.assertRaises(lv.VersionLookupError):
            lv.parse_sha256("not a checksum")

    def test_tags_and_ordering(self):
        self.assertEqual(lv.strip_tag("v4.16.1"), "4.16.1")
        self.assertEqual(lv.strip_tag("1.2.0"), "1.2.0")
        self.assertGreater(lv.version_key("4.16.1"), lv.version_key("4.9.3"))
        self.assertGreater(lv.version_key("4.16.10"), lv.version_key("4.16.9"))

    def test_resolution_with_injected_fetchers(self):
        digest = "c" * 64
        requested = []

        def get_json(url):
            requested.append(url)
            return {"tag_name": "v4.17.0" if "gap-system/gap" in url else "v1.3.0"}

        latest = lv.resolve_latest(get_json,
                                   lambda url: digest + "\n" if url.endswith(".sha256") else "",
                                   lambda url: "d" * 64 if url.endswith("gbnp-1.3.0.tar.gz") else "?")
        self.assertEqual(latest, {"GAP_VERSION": "4.17.0", "GAP_SHA256": digest,
                                  "GBNP_VERSION": "1.3.0", "GBNP_SHA256": "d" * 64})
        self.assertEqual(len(requested), 2)

    def test_outdated(self):
        pinned = lv.parse_env(self.ENV)
        self.assertEqual(lv.outdated(pinned, dict(pinned)), [])
        newer = dict(pinned, GBNP_VERSION="1.3.0")
        self.assertEqual(lv.outdated(pinned, newer), ["GBNP"])
        older = dict(pinned, GAP_VERSION="4.15.0")
        self.assertEqual(lv.outdated(pinned, older), [], "an older release is not an update")

    def test_the_pinned_file_of_the_project_is_well_formed(self):
        values = lv.parse_env((ROOT / "versions.env").read_text())
        for key in lv.KEYS:
            self.assertIn(key, values)
        self.assertRegex(values["GAP_SHA256"], r"^[0-9a-f]{64}$")
        self.assertRegex(values["GBNP_SHA256"], r"^[0-9a-f]{64}$")
        self.assertRegex(values["GAP_VERSION"], r"^\d+\.\d+\.\d+$")


class TexLogTest(unittest.TestCase):
    CLEAN = ("This is pdfTeX\nOverfull \\hbox (3.0pt too wide) in paragraph at lines 1--2\n"
             "Underfull \\hbox (badness 10000) in paragraph at lines 5--6\n"
             "Package hyperref Warning: Token not allowed in a PDF string.\n"
             "Output written on x.pdf (3 pages).\n")

    def test_clean_log(self):
        report = texlog.analyse(self.CLEAN)
        self.assertTrue(report.ok)
        self.assertEqual((report.overfull, report.underfull, report.warnings), (1, 1, 1))

    def test_errors_are_detected(self):
        report = texlog.analyse("! Undefined control sequence.\nl.7 \\foo\n")
        self.assertFalse(report.ok)
        self.assertEqual(report.errors, ["Undefined control sequence."])

    def test_fatal_error_without_bang_line(self):
        self.assertFalse(texlog.analyse("==> Fatal error occurred, no output PDF file produced!\n").ok)

    def test_undefined_references_and_citations(self):
        text = ("LaTeX Warning: Reference `thm:main' on page 3 undefined on input line 40.\n"
                "LaTeX Warning: Citation `AL15' on page 4 undefined on input line 52.\n")
        report = texlog.analyse(text)
        self.assertFalse(report.ok)
        self.assertEqual(report.undefined, ["reference thm:main", "citation AL15"])

    def test_rerun_request(self):
        report = texlog.analyse("LaTeX Warning: Label(s) may have changed. Rerun to get cross-references right.\n")
        self.assertFalse(report.ok)
        self.assertTrue(report.rerun)

    def test_cli(self):
        with tempfile.TemporaryDirectory() as folder:
            good = Path(folder) / "good.log"
            good.write_text(self.CLEAN)
            bad = Path(folder) / "bad.log"
            bad.write_text("! Emergency stop.\n")
            self.assertEqual(quiet(texlog.main, [str(good)]), 0)
            self.assertEqual(quiet(texlog.main, [str(bad)]), 1)
            self.assertEqual(quiet(texlog.main, [str(Path(folder) / "missing.log")]), 1)
            self.assertEqual(quiet(texlog.main, [str(good), "--pdf", str(Path(folder) / "missing.pdf")]), 1)
            self.assertEqual(quiet(texlog.main, [str(good), "--max-warnings", "0"]), 1)


DOCKER_STUB = r"""#!/usr/bin/env bash
# Stand-in for docker: the containers are files in $STUB_STATE, every call is logged.
state="${STUB_STATE:?}"
mkdir -p "${state}"
echo "$*" >> "${state}/calls.log"
subcommand="$1"
shift
case "${subcommand}" in
    run)
        args=("$@")
        for ((i = 0; i < ${#args[@]}; i++)); do
            case "${args[$i]}" in
                --name) name="${args[$((i + 1))]}" ;;
                --label) label="${args[$((i + 1))]}" ;;
            esac
        done
        printf '%s\n' "${label#diagonal.url=}" > "${state}/${name}.url"
        if [ "${STUB_DIES:-0}" = "1" ]; then : > "${state}/${name}.dead"; else : > "${state}/${name}.running"; fi
        echo "container-id-${name}"
        ;;
    inspect)
        format="$2"
        name="$3"
        if [ ! -e "${state}/${name}.url" ]; then echo "Error: No such object: ${name}" >&2; exit 1; fi
        case "${format}" in
            *State.Running*) if [ -e "${state}/${name}.running" ]; then echo true; else echo false; fi ;;
            *Labels*) cat "${state}/${name}.url" ;;
        esac
        ;;
    logs)
        name="${@: -1}"
        if [ -e "${state}/${name}.dead" ]; then
            echo "Traceback (most recent call last): the server could not start"
        else
            echo "[I 00:00:00.000 ServerApp] Jupyter Server 2.21.2 is running at:"
        fi
        ;;
    stop)
        name="${@: -1}"
        rm -f "${state}/${name}.running"
        echo "${name}"
        ;;
    rm)
        name="${@: -1}"
        rm -f "${state}/${name}.url" "${state}/${name}.running" "${state}/${name}.dead"
        ;;
esac
"""


@unittest.skipUnless(shutil.which("bash"), "bash is not installed")
class ServeJupyterTest(TemporaryDirectoryTest):
    """scripts/serve_jupyter.sh is run with a stub `docker` that keeps its containers in files."""

    IMAGE = "img:tag"

    def setUp(self):
        super().setUp()
        stub = self.write("docker", DOCKER_STUB)
        stub.chmod(0o755)
        self.state = self.tmp / "state"
        self.env = dict(os.environ, PATH="%s:%s" % (self.tmp, os.environ["PATH"]), STUB_STATE=str(self.state))
        self.script = str(ROOT / "scripts" / "serve_jupyter.sh")

    def run_script(self, *args, **env):
        return subprocess.run(["bash", self.script, *args], capture_output=True, text=True,
                              env=dict(self.env, **env))

    def start(self, mode="lab", port="18700", project="/proj", **env):
        return self.run_script("start", self.IMAGE, mode, port, project, **env)

    def calls(self, subcommand):
        return [line for line in (self.state / "calls.log").read_text().splitlines()
                if line.split()[0] == subcommand]

    def link_in(self, output):
        return re.search(r"^  (http://127\.0\.0\.1:\d+/\S+)$", output, re.MULTILINE).group(1)

    def test_lab_is_started_in_the_background_and_its_link_is_printed(self):
        done = self.start("lab", "18700")
        self.assertEqual(done.returncode, 0, done.stderr)
        link = self.link_in(done.stdout)
        self.assertRegex(link, r"^http://127\.0\.0\.1:18700/lab\?token=[0-9a-f]{48}$")
        token = link.split("token=")[1]
        (run,) = self.calls("run")
        for expected in ("run -d", "--init", "-p 127.0.0.1:18700:18700", "--port=18700", "-v /proj:/work",
                         "-e JUPYTER_TOKEN=" + token, "--label diagonal.url=" + link, "img:tag jupyter lab",
                         "--ServerApp.root_dir=/work", "--ip=0.0.0.0", "--no-browser"):
            self.assertIn(expected, run)
        self.assertNotIn("--rm", run, "the container is kept, so that its log can be read after a failure")
        self.assertNotIn(":8888", run, "the internal port is the one of the host")

    def test_notebook_mode(self):
        done = self.start("notebook", "18710")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertRegex(self.link_in(done.stdout), r"^http://127\.0\.0\.1:18710/tree\?token=[0-9a-f]{48}$")
        (run,) = self.calls("run")
        for expected in ("jupyter notebook", "--notebook-dir=/work", "--port=18710"):
            self.assertIn(expected, run)

    def test_every_start_uses_a_new_token(self):
        first = self.link_in(self.start("lab", "18701", "/a").stdout)
        second = self.link_in(self.start("lab", "18702", "/b").stdout)
        self.assertNotEqual(first.split("token=")[1], second.split("token=")[1])

    def test_busy_port_is_skipped(self):
        with socket.socket() as busy:
            busy.bind(("127.0.0.1", 0))
            busy.listen(1)
            first = busy.getsockname()[1]
            done = self.start("lab", str(first))
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("port %d is in use" % first, done.stdout)
        port = int(re.search(r"127\.0\.0\.1:(\d+)/lab", self.link_in(done.stdout)).group(1))
        self.assertGreater(port, first)

    def test_url_prints_the_link_of_the_running_server(self):
        self.assertEqual(self.run_script("url", self.IMAGE, "/proj").returncode, 1, "nothing is running yet")
        message = self.run_script("url", self.IMAGE, "/proj").stderr
        self.assertIn("no Jupyter server is running", message)
        link = self.link_in(self.start("lab", "18720").stdout)
        done = self.run_script("url", self.IMAGE, "/proj")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(done.stdout.strip(), "JupyterLab: " + link)

    def test_url_lists_lab_and_notebook(self):
        lab = self.link_in(self.start("lab", "18730").stdout)
        notebook = self.link_in(self.start("notebook", "18731").stdout)
        lines = self.run_script("url", self.IMAGE, "/proj").stdout.splitlines()
        self.assertEqual(lines, ["JupyterLab: " + lab, "Jupyter Notebook: " + notebook])

    def test_starting_twice_reuses_the_running_server(self):
        first = self.link_in(self.start("lab", "18740").stdout)
        again = self.start("lab", "18741")
        self.assertEqual(again.returncode, 0, again.stderr)
        self.assertIn("already running", again.stdout)
        self.assertIn(first, again.stdout)
        self.assertEqual(len(self.calls("run")), 1, "no second container is started")

    def test_servers_of_other_project_directories_are_not_seen(self):
        self.start("lab", "18750", "/one")
        self.assertEqual(self.run_script("url", self.IMAGE, "/two").returncode, 1)
        self.assertEqual(self.run_script("url", self.IMAGE, "/one").returncode, 0)

    def test_stop_ends_the_server_and_removes_the_container(self):
        self.start("lab", "18760")
        done = self.run_script("stop", self.IMAGE, "/proj")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("JupyterLab stopped", done.stdout)
        self.assertEqual(len(self.calls("stop")), 1)
        self.assertEqual(len(self.calls("rm")), 2, "a stale container is removed before the start and after the stop")
        self.assertEqual(self.run_script("url", self.IMAGE, "/proj").returncode, 1)
        self.assertIn("no Jupyter server is running", self.run_script("stop", self.IMAGE, "/proj").stdout)

    def test_logs_are_shown_for_the_running_server(self):
        self.start("lab", "18770")
        done = self.run_script("logs", self.IMAGE, "/proj")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("JupyterLab", done.stdout)
        self.assertIn("is running at", done.stdout)

    def test_foreground_mode_keeps_the_terminal_and_prints_the_link_first(self):
        done = self.start("lab", "18780", JUPYTER_FOREGROUND="1")
        self.assertEqual(done.returncode, 0, done.stderr)
        link = self.link_in(done.stdout)
        (run,) = self.calls("run")
        self.assertIn("run --rm -it --init", run)
        self.assertNotIn(" -d ", run)
        self.assertIn("--label diagonal.url=" + link, run)

    def test_failed_start_reports_the_log_and_fails(self):
        done = self.start("lab", "18790", STUB_DIES="1")
        self.assertEqual(done.returncode, 1)
        self.assertIn("the container stopped", done.stderr)
        self.assertIn("could not start", done.stderr)
        self.assertEqual(self.run_script("url", self.IMAGE, "/proj").returncode, 1)

    def test_invalid_arguments(self):
        self.assertEqual(self.run_script().returncode, 2)
        self.assertEqual(self.run_script("start", self.IMAGE, "lab").returncode, 2)
        self.assertEqual(self.run_script("start", self.IMAGE, "voila", "18800", "/proj").returncode, 2)
        self.assertEqual(self.run_script("url", self.IMAGE).returncode, 2)
        self.assertEqual(self.run_script("dance", self.IMAGE, "/proj").returncode, 2)


class RepositoryLayoutTest(unittest.TestCase):
    """Consistency checks between the files that define the toolchain."""

    def test_notebooks_have_up_to_date_gap_files(self):
        for notebook in sorted((ROOT / "notebook").glob("*.ipynb")):
            target = ROOT / "gap" / (notebook.stem + ".g")
            with self.subTest(notebook=notebook.name):
                self.assertTrue(target.exists(), "run `make gap`")
                expected = nb2g.convert(json.loads(notebook.read_text()), notebook.relative_to(ROOT).as_posix())
                self.assertEqual(target.read_text(), expected, "run `make gap`")

    def test_apt_package_list_has_no_duplicates(self):
        lines = (ROOT / "scripts" / "docker" / "apt-packages.txt").read_text().splitlines()
        packages = [line.strip() for line in lines if line.strip() and not line.lstrip().startswith("#")]
        self.assertEqual(len(packages), len(set(packages)))
        self.assertIn("latexmk", packages)

    def test_lock_file_covers_every_requirement(self):
        def names(path):
            found = set()
            for line in path.read_text().splitlines():
                line = line.split("#")[0].strip()
                if line:
                    found.add(re.split(r"[=<>!~\[ ]", line, maxsplit=1)[0].lower().replace("_", "-"))
            return found

        folder = ROOT / "scripts" / "docker"
        missing = names(folder / "requirements.txt") - names(folder / "requirements.lock")
        self.assertEqual(missing, set(), "run `make lock`")
        for line in (folder / "requirements.lock").read_text().splitlines():
            if line and not line.startswith("#"):
                self.assertRegex(line, r"^[A-Za-z0-9._-]+==[^=\s]+$", "the lock file pins exact versions")

    def test_kernels_of_the_notebooks_are_registered_by_the_dockerfile(self):
        dockerfile = (ROOT / "Dockerfile").read_text()
        installer = (ROOT / "scripts" / "docker" / "install_kernel.sh").read_text()
        self.assertIn("scripts/docker/install_kernel.sh", dockerfile)
        for notebook in sorted((ROOT / "notebook").glob("*.ipynb")):
            kernel = json.loads(notebook.read_text())["metadata"]["kernelspec"]["name"]
            with self.subTest(notebook=notebook.name, kernel=kernel):
                self.assertIn("--name %s " % kernel, installer)

    def test_kernel_is_started_through_the_supervised_launcher(self):
        dockerfile = (ROOT / "Dockerfile").read_text()
        installer = (ROOT / "scripts" / "docker" / "install_kernel.sh").read_text()
        self.assertIn("scripts/docker/gapkernel.py", dockerfile)
        self.assertIn("gapkernel.py", installer)
        self.assertIn("{connection_file}", installer)
        self.assertTrue((ROOT / "scripts" / "docker" / "gapkernel.py").is_file())

    def test_ci_loads_every_key_of_versions_env(self):
        # The workflow appends the lines of versions.env that match a pattern to $GITHUB_ENV, and the
        # image is built from those variables. A pattern without digits dropped GAP_SHA256 and GBNP_SHA256.
        workflow = (ROOT / ".github" / "workflows" / "ci.yml").read_text()
        found = re.search(r"grep -E '([^']+)' versions\.env >> \"\$GITHUB_ENV\"", workflow)
        self.assertIsNotNone(found, "the step that loads versions.env was not found")
        pattern = re.compile(found.group(1))
        lines = [line for line in (ROOT / "versions.env").read_text().splitlines() if line and not line.startswith("#")]
        self.assertEqual({line.split("=")[0] for line in lines if pattern.match(line)}, set(lv.KEYS))
        for key in lv.KEYS:
            with self.subTest(key=key):
                self.assertIn("%s=${{ env.%s }}" % (key, key), workflow, "the key is passed to the image build")

    def test_image_can_export_notebooks_to_pdf(self):
        # nbconvert needs pandoc for the Markdown cells and XeLaTeX for the PDF ("Download as PDF via LaTeX").
        dockerfile = (ROOT / "Dockerfile").read_text()
        for package in ("pandoc", "texlive-xetex", "texlive-plain-generic"):
            with self.subTest(package=package):
                self.assertRegex(dockerfile, r"(?m)^\s+.*\b%s\b" % package)
        checker = ROOT / "scripts" / "docker" / "check_pdf_export.sh"
        self.assertTrue(checker.is_file())
        self.assertIn("check_pdf_export.sh", dockerfile)
        self.assertIn("nbconvert --to pdf", checker.read_text())
        # The layer is the last one that installs software, so that the GAP layers stay cached.
        installed_at = dockerfile.index("texlive-xetex")
        self.assertGreater(installed_at, dockerfile.index("install_gap.sh"))
        self.assertGreater(installed_at, dockerfile.index("install_kernel.sh"))

    def test_dockerfile_declares_the_arguments_of_versions_env(self):
        dockerfile = (ROOT / "Dockerfile").read_text()
        for key in lv.KEYS:
            self.assertIn("ARG %s\n" % key, dockerfile)

    def test_the_tex_notes_are_never_committed_but_still_compiled_locally(self):
        ignored = (ROOT / ".gitignore").read_text().splitlines()
        self.assertIn("/tex/", ignored)
        makefile = (ROOT / "Makefile").read_text()
        self.assertIn("$(wildcard tex/*.tex)", makefile, "every note in tex/ is compiled while it is present")
        self.assertNotIn("export-ignore", (ROOT / ".gitattributes").read_text(),
                         "nothing in tex/ is tracked, so there is nothing to exclude from the archives")

    def test_every_tex_file_of_the_repository_is_compiled_by_make_pdf(self):
        env = {key: value for key, value in os.environ.items()
               if key not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL", "MAKEOVERRIDES")}
        # -B: the commands are listed even when the PDFs of an earlier `make pdf` are up to date.
        output = subprocess.run(["make", "-n", "-B", "pdf"], cwd=str(ROOT), capture_output=True, text=True,
                                env=env).stdout
        for tex in sorted((ROOT / "tex").glob("*.tex")):
            with self.subTest(tex=tex.name):
                self.assertIn(tex.name, output)

    def test_make_pdf_without_tex_sources_is_not_an_error(self):
        # A clone has no tex/ directory: the Makefile must be run on a copy that has none.
        with tempfile.TemporaryDirectory() as folder:
            for name in ("Makefile", "versions.env", "Dockerfile"):
                shutil.copy(str(ROOT / name), folder)
            shutil.copytree(str(ROOT / "scripts" / "docker"), str(Path(folder) / "scripts" / "docker"))
            env = {key: value for key, value in os.environ.items()
                   if key not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL", "MAKEOVERRIDES")}
            done = subprocess.run(["make", "pdf", "USE_DOCKER=0"], cwd=folder, capture_output=True, text=True, env=env)
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("no TeX sources in tex/", done.stdout)
        self.assertNotIn("latexmk", done.stdout)

    def test_license_and_citation_metadata_are_consistent(self):
        license_text = (ROOT / "LICENSE").read_text()
        self.assertIn("GNU GENERAL PUBLIC LICENSE", license_text)
        self.assertIn("Version 3, 29 June 2007", license_text)
        citation = (ROOT / "CITATION.cff").read_text()
        for key in ("cff-version:", "message:", "title:", "authors:", "license: GPL-3.0-or-later"):
            self.assertIn(key, citation)
        attributes = (ROOT / ".gitattributes").read_text()
        for name in ("LICENSE", "CITATION.cff"):
            self.assertRegex(attributes, r"(?m)^%s text eol=lf$" % re.escape(name))

    def test_the_second_notebook_is_present_and_its_g_file_is_generated(self):
        names = {path.name for path in (ROOT / "notebook").glob("*.ipynb")}
        self.assertIn("nichols_dim_8_documented_sqg.ipynb", names)
        self.assertTrue((ROOT / "gap" / "nichols_dim_8_documented_sqg.g").is_file())

    def test_the_rank_four_notebook_is_present_and_its_g_file_is_generated(self):
        names = {path.name for path in (ROOT / "notebook").glob("*.ipynb")}
        self.assertIn("nichols_dim_1024_documented_sqg.ipynb", names)
        self.assertTrue((ROOT / "gap" / "nichols_dim_1024_documented_sqg.g").is_file())
        notebook = json.loads((ROOT / "notebook" / "nichols_dim_1024_documented_sqg.ipynb").read_text())
        code = "\n".join("".join(cell["source"]) for cell in notebook["cells"] if cell["cell_type"] == "code")
        self.assertIn('GBNP.ConfigPrint("x1", "x2", "x3", "x4");', code, "the rank-4 notebook has four generators")
        self.assertIn("SQG_RootVectorsBy", code)
        self.assertIn("SQG_BlockBasis", code)
        self.assertIn("SQG_SpOps", code)
        for cell in notebook["cells"]:
            if cell["cell_type"] == "code":
                self.assertTrue("".join(cell["source"]).isascii(), "the code of the notebook is plain ASCII English")

    @unittest.skipUnless((ROOT / "tex" / "informe_dependencias_gbnp.tex").is_file(),
                         "the report is a local note (tex/ is not versioned)")
    def test_the_local_report_matches_the_second_notebook(self):
        report = (ROOT / "tex" / "informe_dependencias_gbnp.tex").read_text()
        self.assertIn("SQG_", report)
        self.assertIn("GBNP", report)
        notebook = json.loads((ROOT / "notebook" / "nichols_dim_8_documented_sqg.ipynb").read_text())
        code_cells = [cell for cell in notebook["cells"] if cell["cell_type"] == "code"]
        match = re.search(r"desde 1; hay (\d+)\)", report)
        self.assertIsNotNone(match, "the report states how many code cells it numbers")
        self.assertEqual(int(match.group(1)), len(code_cells), "the report counts the code cells of the notebook")


if __name__ == "__main__":
    unittest.main()