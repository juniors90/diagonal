"""Tests of the background runs of notebooks: the worker ``scripts/nbjob.py`` and the launcher ``scripts/bgjob.sh``.

GAP is replaced by a small stand-in. Its behaviour is written in the code cells of the test notebooks as
comments of the form ``# FAKE command argument`` (echo, wait, sleep, child, exit), so that the tests run
without GAP; two tests use the real GAP and are skipped when it is not installed. Docker is replaced by a
stub that runs the command of the container on the host.
"""

import json
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import nb2g  # noqa: E402
import nbjob  # noqa: E402

BGJOB = str(ROOT / "scripts" / "bgjob.sh")
NBJOB = str(ROOT / "scripts" / "nbjob.py")
HAS_PROC = Path("/proc/self/stat").exists()

FAKE_GAP = """#!%(python)s
import os, re, subprocess, sys, time
files = [argument for argument in sys.argv[1:] if argument.endswith(".g")]
if not files:                      # the version query: a program is read from the standard input
    sys.stdin.read()
    print("9.9.9")
    sys.exit(0)
for line in open(files[0], encoding="utf-8").read().splitlines():
    found = re.match(r"#\\s*FAKE (\\w+)\\s*(.*)$", line)
    if not found:
        continue
    command, argument = found.groups()
    if command == "echo":
        print(argument, flush=True)
    elif command == "wait":        # blocks until the file exists
        while not os.path.exists(argument):
            time.sleep(0.05)
    elif command == "sleep":
        time.sleep(float(argument))
    elif command == "child":       # a grandchild whose pid is recorded
        child = subprocess.Popen(["sleep", "60"])
        with open(argument, "w") as handle:
            handle.write(str(child.pid))
    elif command == "exit":
        sys.exit(int(argument))
"""

DOCKER_STUB = r"""#!/usr/bin/env bash
# Stand-in for docker: the command of a container is run on the host; every call is logged.
state="${STUB_STATE:?}"
mkdir -p "${state}"
echo "$*" >> "${state}/calls.log"
subcommand="$1"
shift
alive() {
    local pid
    pid="$(cat "${state}/$1.pid" 2>/dev/null || true)"
    [ -n "${pid}" ] && kill -0 "${pid}" 2>/dev/null && grep -aq nbjob.py "/proc/${pid}/cmdline" 2>/dev/null
}
case "${subcommand}" in
    run)
        if [ "${STUB_FAIL:-0}" = "1" ]; then
            echo "docker: Error response from daemon: boom" >&2
            exit 125
        fi
        args=("$@")
        i=0
        while [ "${i}" -lt "${#args[@]}" ]; do
            case "${args[$i]}" in
                --name) name="${args[$((i + 1))]}"; i=$((i + 2)) ;;
                -v) mount="${args[$((i + 1))]}"; i=$((i + 2)) ;;
                -u | -e | -w | --label | -p | --ulimit) i=$((i + 2)) ;;
                -*) i=$((i + 1)) ;;
                *) break ;;
            esac
        done
        command=("${args[@]:$((i + 1))}")
        if [ "${STUB_DIES:-0}" = "1" ]; then
            echo "exec: python3: executable file not found in \$PATH" > "${state}/${name}.out"
        else
            (cd "${mount%%:*}" && exec nohup "${command[@]}" < /dev/null > "${state}/${name}.out" 2>&1) &
            echo $! > "${state}/${name}.pid"
        fi
        echo "container-id-${name}"
        ;;
    inspect)
        name="${@: -1}"
        if alive "${name}"; then echo true; else echo false; fi
        ;;
    logs)
        name="${@: -1}"
        cat "${state}/${name}.out" 2>/dev/null || true
        ;;
    stop)
        name="${@: -1}"
        pid="$(cat "${state}/${name}.pid" 2>/dev/null || true)"
        if [ -n "${pid}" ]; then kill -TERM "${pid}" 2>/dev/null || true; fi
        for _ in $(seq 1 150); do
            alive "${name}" || break
            sleep 0.1
        done
        echo "${name}"
        ;;
    rm)
        name="${@: -1}"
        pid="$(cat "${state}/${name}.pid" 2>/dev/null || true)"
        if [ -n "${pid}" ]; then kill -KILL "${pid}" 2>/dev/null || true; fi
        rm -f "${state}/${name}.pid" "${state}/${name}.out"
        ;;
esac
exit 0
"""


def make_notebook(*cells, language="gap"):
    """Return a minimal nbformat-4 notebook with the given code cells."""
    return {
        "cells": [{"cell_type": "code", "metadata": {}, "source": text, "execution_count": None, "outputs": []}
                  for text in cells],
        "metadata": {"kernelspec": {"name": "gapcito", "display_name": "GAP", "language": language},
                     "language_info": {"name": "gap"}},
        "nbformat": 4,
        "nbformat_minor": 2,
    }


def process_alive(pid):
    """Return True when the process exists and is not a zombie."""
    try:
        os.kill(pid, 0)
    except OSError:
        return False
    try:
        fields = Path("/proc/%d/stat" % pid).read_text().rsplit(")", 1)[1].split()
        return fields[0] != "Z"
    except (OSError, IndexError):
        return True


def processes_matching(text):
    """Return the pids of the processes whose command line contains ``text`` (Linux only)."""
    found = []
    for entry in Path("/proc").iterdir():
        if entry.name.isdigit() and int(entry.name) != os.getpid():
            try:
                command = (entry / "cmdline").read_bytes().replace(b"\0", b" ").decode("utf-8", "replace")
            except OSError:
                continue
            if text in command and process_alive(int(entry.name)):
                found.append(int(entry.name))
    return found


class LineReader:
    """Collects the lines that a process prints, so that a test can wait for a line without blocking."""

    def __init__(self, stream):
        self.lines = []
        self._thread = threading.Thread(target=self._read, args=(stream,), daemon=True)
        self._thread.start()

    def _read(self, stream):
        for line in stream:
            self.lines.append(line)

    def text(self):
        return "".join(self.lines)


class UnitTest(unittest.TestCase):
    def test_job_stem_strips_directories_and_one_known_extension(self):
        for name in ("a", "a.ipynb", "notebook/a.ipynb", "gap/a.g", "a.g", "build/jobs/a.log", "/abs/dir/a.ipynb",
                     "a.status", "dir\\a.ipynb"):
            with self.subTest(name=name):
                self.assertEqual(nbjob.job_stem(name), "a")
        self.assertEqual(nbjob.job_stem("a.b.ipynb"), "a.b")
        for name in ("", ".ipynb", "gap/.g"):
            with self.subTest(name=name), self.assertRaises(nbjob.JobError):
                nbjob.job_stem(name)

    def test_verdict_follows_the_criteria_of_gaprun(self):
        problems, passed, false_lines = nbjob.judge("a: true\nb: true\nc: false\n", 0, False, 0, 1)
        self.assertEqual((problems, passed, false_lines), ([], 2, 1))
        self.assertEqual(nbjob.judge("Error, boom\nx: true\n", 0, False, 0, 1)[0], ["Error, boom"])
        self.assertEqual(nbjob.judge("x: true\n", 3, False, 0, 1)[0], ["GAP exited with status 3"])
        self.assertEqual(nbjob.judge("x: true\n", -1, True, 5, 1)[0], ["timeout after 5 s"])
        self.assertEqual(nbjob.judge("", 0, False, 0, 2)[0],
                         ["only 0 verification lines found (at least 2 expected)"])
        self.assertEqual(nbjob.judge("Syntax error: oops\nx: true\n", 0, False, 0, 1)[0], ["Syntax error: oops"])

    def test_status_files_are_written_atomically_and_read_back(self):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "sub" / "a.status"
            nbjob.write_status(path, {"job": "a", "state": "running", "message": "two\nlines"})
            self.assertEqual(nbjob.read_status(path), {"job": "a", "state": "running", "message": "two lines"})
            self.assertEqual([item.name for item in path.parent.iterdir()], ["a.status"])
            self.assertEqual(nbjob.read_status(Path(folder) / "missing.status"), {})

    def test_sources_prefer_the_notebook_and_fall_back_to_the_g_file(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "notebook").mkdir()
            (root / "gap").mkdir()
            (root / "notebook" / "a.ipynb").write_text("{}")
            (root / "gap" / "a.g").write_text("")
            (root / "gap" / "b.g").write_text("")
            self.assertEqual(nbjob.find_sources("a", root / "notebook", root / "gap"),
                             (root / "notebook" / "a.ipynb", None))
            self.assertEqual(nbjob.find_sources("b", root / "notebook", root / "gap"),
                             (None, root / "gap" / "b.g"))
            with self.assertRaises(nbjob.JobError) as caught:
                nbjob.find_sources("c", root / "notebook", root / "gap")
            self.assertIn("available: a, b", str(caught.exception))


class JobProjectTest(unittest.TestCase):
    """A throw-away project directory with a stand-in for GAP."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.tmp = Path(self._tmp.name).resolve()
        self.project = self.tmp / "proj"
        (self.project / "notebook").mkdir(parents=True)
        (self.project / "scripts").symlink_to(ROOT / "scripts")
        self.jobs = self.project / "build" / "jobs"
        (self.tmp / "bin").mkdir()
        fake = self.tmp / "bin" / "gap"
        fake.write_text(FAKE_GAP % {"python": sys.executable})
        fake.chmod(0o755)
        self.go = self.tmp / "go"
        self.env = dict(os.environ, GAP=str(fake), PYTHON=sys.executable, JOB_NATIVE="1",
                        PATH="%s:%s" % (self.tmp / "bin", os.environ["PATH"]))
        self.env.pop("GAP_ARGS", None)
        self.addCleanup(self.stop_everything)

    def stop_everything(self):
        self.go.touch()
        for status in self.jobs.glob("*.status"):
            pid = nbjob.read_status(status).get("pid", "")
            if pid.isdigit() and process_alive(int(pid)):
                try:
                    os.kill(int(pid), signal.SIGTERM)
                except OSError:
                    pass
        deadline = time.time() + 10
        for status in self.jobs.glob("*.status"):
            pid = nbjob.read_status(status).get("pid", "")
            while pid.isdigit() and process_alive(int(pid)) and time.time() < deadline:
                time.sleep(0.05)
        for pidfile in self.tmp.glob("*.pid"):
            try:
                os.kill(int(pidfile.read_text()), signal.SIGKILL)
            except (OSError, ValueError):
                pass

    def add_notebook(self, name, *cells, language="gap"):
        notebook = make_notebook(*cells, language=language)
        path = self.project / "notebook" / (name + ".ipynb")
        path.write_text(json.dumps(notebook), encoding="utf-8")
        return notebook

    def wait_for(self, condition, what, timeout=20.0):
        deadline = time.time() + timeout
        while time.time() < deadline:
            if condition():
                return
            time.sleep(0.05)
        self.fail("timed out waiting for: " + what)

    def status(self, name="demo"):
        return nbjob.read_status(self.jobs / (name + ".status"))

    def log(self, name="demo"):
        path = self.jobs / (name + ".log")
        return path.read_text(encoding="utf-8") if path.exists() else ""

    def worker(self, *args, env=None, timeout=60):
        return subprocess.run([sys.executable, NBJOB, *args], cwd=str(self.project), env=env or self.env,
                              capture_output=True, text=True, timeout=timeout)

    def popen(self, command, **kwargs):
        """Start a process whose output is read through a pipe; the pipe is closed at the end of the test."""
        process = subprocess.Popen(command, env=self.env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                   text=True, **kwargs)
        self.addCleanup(process.stdout.close)
        return process

    def start_worker(self, *args):
        return self.popen([sys.executable, NBJOB, *args], cwd=str(self.project))


class WorkerTest(JobProjectTest):
    def test_successful_run_writes_header_output_footer_and_status(self):
        notebook = self.add_notebook("demo", "# FAKE echo step one: true", "# FAKE echo step two: true\n# FAKE echo a plain line")
        done = self.worker("demo")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        log = self.log()
        self.assertTrue(log.startswith("==== diagonal job: demo ===="), log)
        for expected in ("source:   notebook/demo.ipynb (converted to build/jobs/demo.g)", "GAP:      9.9.9",
                         "runner:   native", "step one: true", "a plain line",
                         "==== finished: ok (GAP 9.9.9, ", "2 checks passed"):
            self.assertIn(expected, log)
        status = self.status()
        self.assertEqual((status["state"], status["checks"], status["problems"], status["exit"]),
                         ("ok", "2", "0", "0"))
        self.assertEqual((status["job"], status["runner"], status["log"]), ("demo", "native", "build/jobs/demo.log"))
        self.assertTrue(status["finished"].isdigit() and float(status["seconds"]) >= 0)
        self.assertEqual((self.jobs / "demo.g").read_text(), nb2g.convert(notebook, "notebook/demo.ipynb"))

    def test_an_error_message_fails_the_job(self):
        self.add_notebook("demo", "# FAKE echo x: true\n# FAKE echo Error, something broke")
        done = self.worker("demo")
        self.assertEqual(done.returncode, 1)
        self.assertEqual(self.status()["state"], "failed")
        self.assertEqual(self.status()["message"], "Error, something broke")
        self.assertIn("==== finished: FAILED", self.log())
        self.assertIn("  - Error, something broke", self.log())

    def test_a_nonzero_exit_status_fails_the_job(self):
        self.add_notebook("demo", "# FAKE echo a: true\n# FAKE exit 3")
        self.assertEqual(self.worker("demo").returncode, 1)
        self.assertEqual(self.status()["message"], "GAP exited with status 3")

    def test_too_few_verification_lines_fail_the_job(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        self.assertEqual(self.worker("demo").returncode, 0)
        self.assertEqual(self.worker("demo", "--min-checks", "2").returncode, 1)
        self.assertEqual(self.status()["message"], "only 1 verification lines found (at least 2 expected)")

    def test_the_log_grows_while_the_job_runs(self):
        self.add_notebook("demo", "# FAKE echo first line: true", "# FAKE wait %s" % self.go,
                          "# FAKE echo second line: true")
        process = self.start_worker("demo")
        self.addCleanup(process.wait)
        self.wait_for(lambda: "first line: true" in self.log(), "the first line in the log")
        self.assertEqual(self.status()["state"], "running")
        self.assertNotIn("finished", self.log())
        self.assertNotIn("second line", self.log())
        self.go.touch()
        self.assertEqual(process.wait(timeout=20), 0)
        self.assertIn("second line: true", self.log())
        self.assertEqual(self.status()["state"], "ok")

    @unittest.skipUnless(HAS_PROC, "needs /proc")
    def test_sigterm_stops_gap_and_everything_it_started(self):
        pidfile = self.tmp / "child.pid"
        self.add_notebook("demo", "# FAKE child %s\n# FAKE echo started: true\n# FAKE wait %s" % (pidfile, self.tmp / "never"))
        process = self.start_worker("demo")
        self.addCleanup(process.wait)
        self.wait_for(lambda: pidfile.exists() and "started: true" in self.log(), "GAP to be running")
        child = int(pidfile.read_text())
        self.assertTrue(process_alive(child))
        process.send_signal(signal.SIGTERM)
        self.assertEqual(process.wait(timeout=20), 3)
        self.assertEqual(self.status()["state"], "stopped")
        self.assertEqual(self.status()["message"], "stopped on request")
        self.assertIn("==== stopped on request after", self.log())
        self.wait_for(lambda: not process_alive(child), "the grandchild to be killed", timeout=10)

    def test_timeout_fails_the_job(self):
        self.add_notebook("demo", "# FAKE echo a: true\n# FAKE sleep 30")
        started = time.time()
        done = self.worker("demo", "--timeout", "1")
        self.assertEqual(done.returncode, 1)
        self.assertLess(time.time() - started, 25)
        self.assertEqual(self.status()["message"], "timeout after 1 s")
        self.assertIn("timeout after 1 s", self.log())

    def test_a_g_file_without_notebook_is_run_as_it_is(self):
        (self.project / "gap").mkdir()
        (self.project / "gap" / "solo.g").write_text("# FAKE echo only: true\n")
        self.assertEqual(self.worker("gap/solo.g").returncode, 0)
        self.assertIn("gap/solo.g (copied to build/jobs/solo.g)", self.log("solo"))
        self.assertEqual(self.status("solo")["checks"], "1")

    def test_the_name_can_carry_directory_and_extension(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        for name in ("demo", "demo.ipynb", "notebook/demo.ipynb", "gap/demo.g"):
            with self.subTest(name=name):
                self.assertEqual(self.worker(name).returncode, 0)
                self.assertEqual(self.status()["state"], "ok")
        self.assertEqual([path.name for path in self.jobs.glob("*.status")], ["demo.status"])

    def test_unknown_name_is_reported(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        done = self.worker("nope")
        self.assertEqual(done.returncode, 2)
        self.assertIn("no notebook or .g file named 'nope' (available: demo)", done.stderr)
        self.assertEqual(self.status("nope")["state"], "failed")

    def test_notebook_of_another_language_is_refused(self):
        self.add_notebook("demo", "print(1)", language="python")
        done = self.worker("demo")
        self.assertEqual(done.returncode, 2)
        self.assertIn("is not a GAP notebook", done.stderr)
        self.assertEqual(self.status()["state"], "failed")

    def test_missing_gap_is_reported(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        done = self.worker("demo", env=dict(self.env, GAP=str(self.tmp / "no-such-gap")))
        self.assertEqual(done.returncode, 2)
        self.assertIn("GAP was not found", done.stderr)
        self.assertEqual(self.status()["state"], "failed")

    @unittest.skipUnless(shutil.which("gap"), "GAP is not installed")
    def test_real_gap(self):
        self.add_notebook("demo", 'x := 2 + 3;;\nPrint("x = 5: ", x = 5, "\\n");', 'Print("second: ", true, "\\n");')
        env = {key: value for key, value in self.env.items() if key != "GAP"}
        env["PATH"] = os.environ["PATH"]      # without the stand-in
        done = self.worker("demo", "--min-checks", "2", env=env)
        self.assertEqual(done.returncode, 0, done.stderr + self.log())
        self.assertIn("2 checks passed", self.log())
        self.assertRegex(self.log(), r"GAP:      \d+\.\d+")


class LauncherTest(JobProjectTest):
    """scripts/bgjob.sh with jobs that run on the host (JOB_NATIVE=1)."""

    def bgjob(self, *args, **env):
        return subprocess.run(["bash", BGJOB, *args], capture_output=True, text=True, timeout=120,
                              env=dict(self.env, **env))

    def start(self, name="demo", **env):
        return self.bgjob("start", "img:tag", str(self.project), name, **env)

    def follow(self, name="demo"):
        return self.bgjob("follow", str(self.project), name)

    def list(self):
        return self.bgjob("list", str(self.project)).stdout

    def finished(self, name="demo"):
        return lambda: self.status(name).get("state") in ("ok", "failed", "stopped", "died")

    def test_start_returns_at_once_and_the_job_can_be_followed_afterwards(self):
        self.add_notebook("demo", "# FAKE echo a: true", "# FAKE wait %s" % self.go, "# FAKE echo b: true")
        started = self.start()
        self.assertEqual(started.returncode, 0, started.stderr)
        for expected in ("job demo is running in the background (GAP 9.9.9)", "build/jobs/demo.log",
                         "make follow NB=demo", "make cancel NB=demo"):
            self.assertIn(expected, started.stdout)
        self.assertEqual(self.status()["state"], "running")
        listing = self.list()
        self.assertRegex(listing, r"(?m)^demo\s+running\s+\d\d:\d\d:\d\d\s+\d+ log lines in build/jobs/demo.log")
        self.go.touch()
        self.wait_for(self.finished(), "the job to end")
        done = self.follow()
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("a: true", done.stdout)
        self.assertIn("b: true", done.stdout)
        self.assertIn("== job demo: ok (2 checks passed", done.stdout)
        self.assertRegex(self.list(), r"(?m)^demo\s+ok\s+\S+ s\s+2 checks passed \(log: build/jobs/demo.log\)")

    def test_follow_waits_for_the_end_of_a_running_job(self):
        self.add_notebook("demo", "# FAKE echo a: true", "# FAKE wait %s" % self.go, "# FAKE echo b: true")
        self.assertEqual(self.start().returncode, 0)
        process = self.popen(["bash", BGJOB, "follow", str(self.project), "demo"])
        reader = LineReader(process.stdout)
        self.wait_for(lambda: "a: true" in reader.text(), "the first line to be followed")
        self.assertIsNone(process.poll(), "follow must wait while the job runs")
        self.go.touch()
        self.assertEqual(process.wait(timeout=30), 0)
        self.wait_for(lambda: "== job demo: ok" in reader.text(), "the summary")
        self.assertIn("b: true", reader.text())

    def test_follow_never_loses_the_last_lines_of_a_job_that_ends_at_once(self):
        # The job prints its last lines and ends in the same moment in which `follow` notices it.
        for attempt in range(8):
            with self.subTest(attempt=attempt):
                go = self.tmp / ("go%d" % attempt)
                self.add_notebook("demo", "# FAKE echo first: true", "# FAKE wait %s" % go,
                                  "# FAKE echo last line %d: true" % attempt)
                self.assertEqual(self.start().returncode, 0)
                process = self.popen(["bash", BGJOB, "follow", str(self.project), "demo"])
                reader = LineReader(process.stdout)
                self.wait_for(lambda: "first: true" in reader.text(), "the first line to be followed")
                go.touch()
                self.assertEqual(process.wait(timeout=30), 0)
                self.wait_for(lambda: "== job demo: ok" in reader.text(), "the summary")
                text = reader.text()
                self.assertIn("last line %d: true" % attempt, text)
                self.assertIn("==== finished: ok", text, "the footer of the log is shown before the summary")
                self.assertLess(text.index("==== finished: ok"), text.index("== job demo: ok"))
                self.assertEqual(text.count("first: true"), 1, "no line is shown twice")

    def test_the_only_notebook_is_used_when_no_name_is_given(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        started = self.bgjob("start", "img:tag", str(self.project))
        self.assertEqual(started.returncode, 0, started.stderr)
        self.wait_for(self.finished(), "the job to end")
        done = self.bgjob("follow", str(self.project))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("== job demo: ok", done.stdout)

    def test_a_name_is_required_when_there_are_several_notebooks(self):
        self.add_notebook("first", "# FAKE echo a: true")
        self.add_notebook("second", "# FAKE echo a: true")
        done = self.bgjob("start", "img:tag", str(self.project))
        self.assertEqual(done.returncode, 2)
        self.assertIn("which one?", done.stderr)
        self.assertIn("first, second", done.stderr)
        self.assertFalse(self.jobs.exists() and list(self.jobs.glob("*.status")))

    def test_unknown_notebook_is_reported_with_the_available_names(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        done = self.start("nope")
        self.assertEqual(done.returncode, 2)
        self.assertIn("no notebook or .g file named 'nope' (available: demo)", done.stderr)

    def test_the_name_may_be_a_path_with_extension(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        for name in ("notebook/demo.ipynb", "gap/demo.g", "demo.ipynb", "demo.g", "demo"):
            with self.subTest(name=name):
                started = self.start(name)
                self.assertEqual(started.returncode, 0, started.stderr)
                self.wait_for(self.finished(), "the job to end")
                self.assertIn("job demo", started.stdout)
        self.assertEqual([path.name for path in self.jobs.glob("*.status")], ["demo.status"])

    def test_a_failed_job_makes_follow_fail(self):
        self.add_notebook("demo", "# FAKE echo a: true\n# FAKE echo Error, boom")
        self.assertEqual(self.start().returncode, 0)
        self.wait_for(self.finished(), "the job to end")
        done = self.follow()
        self.assertEqual(done.returncode, 1)
        self.assertIn("== job demo: FAILED - Error, boom (log: build/jobs/demo.log)", done.stdout)
        self.assertRegex(self.list(), r"(?m)^demo\s+failed\s+\S+ s\s+Error, boom")

    def test_starting_a_running_job_again_reports_it(self):
        self.add_notebook("demo", "# FAKE wait %s" % self.go)
        self.assertEqual(self.start().returncode, 0)
        pid = self.status()["pid"]
        again = self.start()
        self.assertEqual(again.returncode, 0)
        self.assertIn("job demo is already running", again.stdout)
        self.assertEqual(self.status()["pid"], pid)

    def test_a_finished_job_can_be_started_again(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        self.assertEqual(self.start().returncode, 0)
        self.wait_for(self.finished(), "the first run to end")
        first = self.status()["started"]
        time.sleep(1.1)
        self.assertEqual(self.start().returncode, 0)
        self.wait_for(lambda: self.status()["started"] != first and self.finished()(), "the second run to end")
        self.assertEqual(self.log().count("==== diagonal job: demo ===="), 1, "the log is replaced by the new run")

    @unittest.skipUnless(HAS_PROC, "needs /proc")
    def test_stop_ends_the_job_and_everything_it_started(self):
        pidfile = self.tmp / "child.pid"
        self.add_notebook("demo", "# FAKE child %s\n# FAKE echo started: true\n# FAKE wait %s" % (pidfile, self.tmp / "never"))
        self.assertEqual(self.start().returncode, 0)
        self.wait_for(lambda: pidfile.exists() and "started: true" in self.log(), "GAP to be running")
        child = int(pidfile.read_text())
        stopped = self.bgjob("stop", str(self.project), "demo")
        self.assertEqual(stopped.returncode, 0, stopped.stderr)
        self.assertIn("job demo stopped", stopped.stdout)
        self.assertEqual(self.status()["state"], "stopped")
        self.assertRegex(self.list(), r"(?m)^demo\s+stopped\s")
        self.wait_for(lambda: not process_alive(child), "the grandchild to be killed", timeout=10)
        again = self.bgjob("stop", str(self.project), "demo")
        self.assertIn("job demo is not running (state: stopped)", again.stdout)

    @unittest.skipUnless(HAS_PROC, "needs /proc")
    def test_ctrl_c_detaches_and_the_job_keeps_running(self):
        self.add_notebook("demo", "# FAKE echo a: true", "# FAKE wait %s" % self.go, "# FAKE echo b: true")
        self.assertEqual(self.start().returncode, 0)
        process = self.popen(["bash", BGJOB, "follow", str(self.project), "demo"], start_new_session=True)
        reader = LineReader(process.stdout)
        self.wait_for(lambda: "a: true" in reader.text(), "the first line to be followed")
        os.killpg(process.pid, signal.SIGINT)      # what Ctrl-C does in a terminal
        self.assertEqual(process.wait(timeout=20), 0)
        self.wait_for(lambda: "detached" in reader.text(), "the message of the detach")
        self.assertIn("the job demo keeps running", reader.text())
        self.assertEqual(self.status()["state"], "running")
        self.assertEqual(processes_matching("bgjob.sh follow %s" % self.project), [],
                         "no process of the display is left behind")
        self.go.touch()
        self.wait_for(self.finished(), "the job to end")
        self.assertEqual(self.status()["state"], "ok")

    @unittest.skipUnless(HAS_PROC, "needs /proc")
    def test_a_job_whose_process_disappeared_is_reported_as_died(self):
        self.add_notebook("demo", "# FAKE wait %s" % self.go)
        self.assertEqual(self.start().returncode, 0)
        os.kill(int(self.status()["pid"]), signal.SIGKILL)
        self.wait_for(lambda: not process_alive(int(self.status()["pid"])), "the worker to disappear")
        self.assertRegex(self.list(), r"(?m)^demo\s+died\s")
        self.assertEqual(self.status()["state"], "died")
        self.assertIn("job died", self.log())
        done = self.follow()
        self.assertEqual(done.returncode, 1)
        self.assertIn("== job demo: died", done.stdout)

    def test_timeout_is_passed_to_the_worker(self):
        self.add_notebook("demo", "# FAKE echo a: true\n# FAKE sleep 30")
        self.assertEqual(self.start(JOB_TIMEOUT="1").returncode, 0)
        self.wait_for(self.finished(), "the timeout")
        self.assertEqual(self.status()["message"], "timeout after 1 s")

    def test_the_minimum_of_checks_is_passed_to_the_worker(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        self.assertEqual(self.start(JOB_MIN_CHECKS="3").returncode, 0)
        self.wait_for(self.finished(), "the job to end")
        self.assertEqual(self.status()["state"], "failed")
        self.assertIn("at least 3 expected", self.status()["message"])

    def test_list_without_jobs_and_follow_without_jobs(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        self.assertIn("no background jobs", self.list())
        done = self.bgjob("follow", str(self.project))
        self.assertEqual(done.returncode, 2)
        self.assertIn("there are no background jobs yet", done.stderr)
        done = self.follow("demo")
        self.assertEqual(done.returncode, 2)
        self.assertIn("no job named 'demo'", done.stderr)

    def test_invalid_arguments(self):
        for args in ((), ("start",), ("start", "img:tag"), ("follow",), ("list",), ("bogus", str(self.project))):
            with self.subTest(args=args):
                self.assertEqual(self.bgjob(*args).returncode, 2)


class DockerLauncherTest(JobProjectTest):
    """scripts/bgjob.sh with a stub `docker` that runs the command of the container on the host."""

    IMAGE = "img:tag"

    def setUp(self):
        super().setUp()
        stub = self.tmp / "bin" / "docker"
        stub.write_text(DOCKER_STUB)
        stub.chmod(0o755)
        self.state = self.tmp / "state"
        self.env.update(STUB_STATE=str(self.state), JOB_NATIVE="0")
        self.addCleanup(self.stop_stub_jobs)

    def stop_stub_jobs(self):
        self.go.touch()
        for pidfile in self.state.glob("*.pid"):
            try:
                os.kill(int(pidfile.read_text()), signal.SIGKILL)
            except (OSError, ValueError):
                pass

    def bgjob(self, *args, **env):
        return subprocess.run(["bash", BGJOB, *args], capture_output=True, text=True, timeout=120,
                              env=dict(self.env, **env))

    def start(self, name="demo", **env):
        return self.bgjob("start", self.IMAGE, str(self.project), name, **env)

    def calls(self, subcommand):
        path = self.state / "calls.log"
        lines = path.read_text().splitlines() if path.exists() else []
        return [line for line in lines if line.split()[0] == subcommand]

    def test_the_job_is_started_in_a_detached_container_of_the_image(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        started = self.start()
        self.assertEqual(started.returncode, 0, started.stderr)
        (run,) = self.calls("run")
        name = run.split("--name ")[1].split()[0]
        self.assertRegex(name, r"^img-job-demo-\d+$")
        for expected in ("run -d --init --ulimit core=0", "-u %d:%d" % (os.getuid(), os.getgid()), "-e HOME=/tmp",
                         "-v %s:/work" % self.project, "-w /work",
                         "img:tag python3 scripts/nbjob.py demo --runner docker:%s --timeout 0 --min-checks 1" % name):
            self.assertIn(expected, run)
        self.assertNotIn("--rm", run, "the container is kept, so that its output can be read after a failure")
        self.assertEqual(self.status()["runner"], "docker:" + name)
        self.wait_for(lambda: self.status()["state"] == "ok", "the job to end")
        done = self.bgjob("follow", str(self.project), "demo")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("== job demo: ok (1 checks passed", done.stdout)

    def test_the_names_of_the_containers_depend_on_the_project_directory(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        other = self.tmp / "other"
        (other / "notebook").mkdir(parents=True)
        (other / "scripts").symlink_to(ROOT / "scripts")
        shutil.copy(str(self.project / "notebook" / "demo.ipynb"), str(other / "notebook"))
        self.assertEqual(self.start().returncode, 0)
        self.assertEqual(self.bgjob("start", self.IMAGE, str(other), "demo").returncode, 0)
        names = [run.split("--name ")[1].split()[0] for run in self.calls("run")]
        self.assertEqual(len(set(names)), 2)

    def test_stop_asks_the_container_to_stop_and_removes_it(self):
        self.add_notebook("demo", "# FAKE echo a: true\n# FAKE wait %s" % self.go)
        self.assertEqual(self.start().returncode, 0)
        self.wait_for(lambda: "a: true" in self.log(), "GAP to be running")
        stopped = self.bgjob("stop", str(self.project), "demo")
        self.assertEqual(stopped.returncode, 0, stopped.stderr)
        self.assertIn("job demo stopped", stopped.stdout)
        (stop,) = self.calls("stop")
        self.assertIn("-t 10 img-job-demo-", stop)
        self.assertTrue(self.calls("rm"))
        self.assertEqual(self.status()["state"], "stopped")

    @unittest.skipUnless(HAS_PROC, "needs /proc")
    def test_a_container_that_disappeared_is_reported_as_died(self):
        self.add_notebook("demo", "# FAKE wait %s" % self.go)
        self.assertEqual(self.start().returncode, 0)
        name = self.status()["runner"].split(":", 1)[1]
        pid = int((self.state / (name + ".pid")).read_text())
        subprocess.run(["bash", str(self.tmp / "bin" / "docker"), "rm", "-f", name], env=self.env, check=True)
        self.wait_for(lambda: not process_alive(pid), "the worker to be killed")
        self.assertRegex(self.bgjob("list", str(self.project)).stdout, r"(?m)^demo\s+died\s")
        self.assertEqual(self.bgjob("follow", str(self.project), "demo").returncode, 1)

    def test_a_container_that_cannot_be_created_fails_the_start(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        done = self.start(STUB_FAIL="1")
        self.assertEqual(done.returncode, 1)
        self.assertIn("the container could not be started", done.stderr)
        self.assertFalse((self.jobs / "demo.status").exists())

    def test_a_container_that_dies_at_once_shows_its_output(self):
        self.add_notebook("demo", "# FAKE echo a: true")
        done = self.start(STUB_DIES="1")
        self.assertEqual(done.returncode, 1)
        self.assertIn("the job did not start", done.stderr)
        self.assertIn("executable file not found", done.stderr)
        self.assertFalse((self.jobs / "demo.status").exists())


@unittest.skipUnless(shutil.which("make"), "make is not installed")
class MakefileTest(unittest.TestCase):
    def make(self, *args, dry=True):
        """Return the output of make (with -n: the commands that it would run).

        The settings of an enclosing make (for example USE_DOCKER=0) are ignored.
        """
        env = {key: value for key, value in os.environ.items()
               if key not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL", "MAKEOVERRIDES", "USE_DOCKER", "NB", "JOB_TIMEOUT")}
        command = ["make"] + (["-n"] if dry else []) + ["USE_DOCKER=1", *args]
        return subprocess.run(command, cwd=str(ROOT), capture_output=True, text=True, env=env).stdout

    def test_background_targets_call_the_launcher(self):
        docker = self.make("bg", "NB=demo", "JOB_TIMEOUT=60", "MIN_CHECKS=3")
        self.assertIn("JOB_NATIVE=0 JOB_TIMEOUT=60 JOB_MIN_CHECKS=3", docker)
        self.assertRegex(docker, r'bash scripts/bgjob.sh start \S+:\S+ ".+" "demo"')
        self.assertIn("JOB_NATIVE=1", self.make("bg", "USE_DOCKER=0", "NB=demo"))
        self.assertRegex(self.make("follow", "NB=demo"), r'bash scripts/bgjob.sh follow ".+" "demo"')
        self.assertRegex(self.make("cancel", "NB=demo"), r'bash scripts/bgjob.sh stop ".+" "demo"')
        self.assertRegex(self.make("jobs"), r'bash scripts/bgjob.sh list ".+"')

    def test_the_targets_are_listed_by_help(self):
        listing = self.make("help", dry=False)
        for target in ("bg", "follow", "jobs", "cancel"):
            self.assertRegex(listing, r"(?m)^  %s\s" % target)


if __name__ == "__main__":
    unittest.main()