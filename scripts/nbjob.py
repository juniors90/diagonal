#!/usr/bin/env python3
"""Run a notebook in GAP as a background job and keep a live log of the run.

The notebook is converted to a ``.g`` file (the conversion of ``make gap``), the file is run in a
fresh GAP session, and everything GAP prints is written to ``build/jobs/NAME.log`` while the run is
in progress, so that the log can be followed with ``tail -f``. The log starts with a header and ends
with a footer that states the verdict (the criteria of ``gaprun.py``). The state of the run is kept
in ``build/jobs/NAME.status``, a file of ``key=value`` lines that is replaced atomically on every
change; ``scripts/bgjob.sh`` reads it.

NAME is the name of the notebook, with or without directory and extension: ``name``,
``notebook/name.ipynb`` or ``gap/name.g``. When no notebook of that name exists, ``gap/NAME.g`` is
run as it is. The file that is run is a snapshot, ``build/jobs/NAME.g``, so that editing the
notebook while the job runs does not change the run.

Keys of the status file::

    job, state, runner, pid, started, started_text, finished, seconds, gap, log, source,
    checks, false_lines, problems, exit, message

``state`` is ``starting`` (written by ``bgjob.sh``), ``running``, ``ok``, ``failed`` or ``stopped``.
The launcher adds ``died`` when the process that ran the job has disappeared without a verdict.

Usage::

    nbjob.py name
    nbjob.py notebook/name.ipynb --timeout 3600 --min-checks 10

Exit status: 0 when the run succeeded, 1 when it failed, 2 when the job could not be started and
3 when it was stopped by a signal (SIGTERM, SIGINT or SIGHUP).
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import signal
import subprocess
import sys
import time
import traceback
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import gaplib
import nb2g

KNOWN_SUFFIXES = (".ipynb", ".g", ".log", ".status")
GRACE_SECONDS = 5.0
EXIT_OK, EXIT_FAILED, EXIT_NOT_STARTED, EXIT_STOPPED = 0, 1, 2, 3


class JobError(Exception):
    """Raised for a job that cannot be started (unknown name, notebook of another language, ...)."""


# ---------------------------------------------------------------------------------------
# Names and sources
# ---------------------------------------------------------------------------------------

def job_stem(name: str) -> str:
    """Return the name of a job: directory and one known extension are removed (``a/b.ipynb`` -> ``b``)."""
    base = name.replace("\\", "/").rsplit("/", 1)[-1]
    for suffix in KNOWN_SUFFIXES:
        if base.endswith(suffix):
            base = base[: -len(suffix)]
            break
    if not base:
        raise JobError("empty notebook name")
    return base


def available_jobs(notebook_dir: Path, gap_dir: Path) -> List[str]:
    """Return the names of the notebooks and ``.g`` files that can be run."""
    stems = {path.stem for path in notebook_dir.glob("*.ipynb")} | {path.stem for path in gap_dir.glob("*.g")}
    return sorted(stems)


def find_sources(stem: str, notebook_dir: Path, gap_dir: Path) -> Tuple[Optional[Path], Optional[Path]]:
    """Return ``(notebook, gap_file)``; the notebook is preferred and the ``.g`` file is the fallback."""
    notebook = notebook_dir / (stem + ".ipynb")
    gap_file = gap_dir / (stem + ".g")
    if notebook.is_file():
        return notebook, None
    if gap_file.is_file():
        return None, gap_file
    names = available_jobs(notebook_dir, gap_dir)
    raise JobError("no notebook or .g file named %r (available: %s)" % (stem, ", ".join(names) or "none"))


def prepare_gap_file(notebook: Optional[Path], gap_file: Optional[Path], target: Path) -> str:
    """Write the file that is run to ``target`` and return a description of its origin."""
    target.parent.mkdir(parents=True, exist_ok=True)
    if notebook is not None:
        try:
            data = json.loads(notebook.read_text(encoding="utf-8"))
            if "gap" not in nb2g.notebook_language(data):
                raise JobError("%s is not a GAP notebook" % notebook)
            text = nb2g.convert(data, notebook.as_posix())
        except (ValueError, OSError) as exc:
            raise JobError("%s cannot be converted: %s" % (notebook, exc))
        target.write_text(text, encoding="utf-8")
        return "%s (converted to %s)" % (notebook.as_posix(), target.as_posix())
    shutil.copyfile(str(gap_file), str(target))
    return "%s (copied to %s)" % (gap_file.as_posix(), target.as_posix())


# ---------------------------------------------------------------------------------------
# Status file
# ---------------------------------------------------------------------------------------

def read_status(path: Path) -> Dict[str, str]:
    """Return the ``key=value`` pairs of a status file (an empty dictionary when it does not exist)."""
    values: Dict[str, str] = {}
    try:
        for line in path.read_text(encoding="utf-8").splitlines():
            key, sep, value = line.partition("=")
            if sep:
                values[key] = value
    except OSError:
        pass
    return values


def write_status(path: Path, values: Dict[str, str]) -> None:
    """Replace a status file atomically, so that readers never see a partial file."""
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp%d" % os.getpid())
    text = "".join("%s=%s\n" % (key, str(value).replace("\n", " ")) for key, value in values.items())
    temporary.write_text(text, encoding="utf-8")
    os.replace(str(temporary), str(path))


# ---------------------------------------------------------------------------------------
# Log texts and verdict
# ---------------------------------------------------------------------------------------

def header_text(stem: str, source: str, gap: str, version: str, runner: str, started_text: str,
                timeout: float) -> str:
    lines = [
        "==== diagonal job: %s ====" % stem,
        "source:   %s" % source,
        "GAP:      %s (%s)" % (version, gap),
        "runner:   %s" % runner,
        "started:  %s" % started_text,
    ]
    if timeout > 0:
        lines.append("timeout:  %s" % gaplib.format_seconds(timeout))
    lines.append("==== output of GAP ====")
    return "\n".join(lines) + "\n"


def judge(output: str, returncode: int, timed_out: bool, timeout: float, min_checks: int) -> Tuple[List[str], int, int]:
    """Return ``(problems, passed, false_lines)`` for the output of a finished run (the criteria of gaprun.py)."""
    problems = gaplib.detect_failures(output)
    if timed_out:
        problems.insert(0, "timeout after %.0f s" % timeout)
    elif returncode != 0 and not problems:
        problems.append("GAP exited with status %d" % returncode)
    passed, false_lines = gaplib.count_checks(output)
    if passed < min_checks:
        problems.append("only %d verification lines found (at least %d expected)" % (passed, min_checks))
    return gaplib.unique(problems), passed, false_lines


def footer_text(state: str, version: str, seconds: float, passed: int, false_lines: int, problems: List[str]) -> str:
    duration = gaplib.format_seconds(seconds)
    if state == "ok":
        note = "" if not false_lines else ", %d line(s) ending with ': false' (informational)" % false_lines
        return "\n==== finished: ok (GAP %s, %s, %d checks passed%s) ====\n" % (version, duration, passed, note)
    if state == "stopped":
        return "\n==== stopped on request after %s (%d checks passed so far) ====\n" % (duration, passed)
    lines = ["", "==== finished: FAILED (GAP %s, %s, %d checks passed) ====" % (version, duration, passed)]
    lines += ["  - %s" % problem for problem in problems[:10]]
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------------------------------
# Running GAP
# ---------------------------------------------------------------------------------------

class Control:
    """Remembers a request to stop (a signal) so that the main loop can act on it."""

    def __init__(self) -> None:
        self.stop_signal: Optional[int] = None

    def request_stop(self, signum, frame) -> None:  # noqa: ARG002 (signature of a signal handler)
        self.stop_signal = signum

    def install(self) -> None:
        for name in ("SIGTERM", "SIGINT", "SIGHUP"):
            signal.signal(getattr(signal, name), self.request_stop)


def terminate_group(process: subprocess.Popen, grace: float = GRACE_SECONDS) -> None:
    """GAP and everything it started are asked to stop and, after ``grace`` seconds, killed."""
    try:
        os.killpg(process.pid, signal.SIGTERM)
    except (ProcessLookupError, PermissionError):
        pass
    try:
        process.wait(timeout=grace)
    except subprocess.TimeoutExpired:
        pass
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except (ProcessLookupError, PermissionError):
        pass
    process.wait()


def run_job(args: argparse.Namespace) -> int:
    jobs: Path = args.jobs_dir
    stem = job_stem(args.name)
    status_path = jobs / (stem + ".status")
    log_path = jobs / (stem + ".log")
    now = time.time()
    status: Dict[str, str] = {
        "job": stem,
        "state": "starting",
        "runner": args.runner,
        "pid": str(os.getpid()),
        "started": str(int(now)),
        "started_text": time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(now)),
        "log": log_path.as_posix(),
    }
    control = Control()
    control.install()

    def update(**values: object) -> None:
        status.update({key: str(value) for key, value in values.items()})
        write_status(status_path, status)

    try:
        notebook, gap_file = find_sources(stem, args.notebook_dir, args.gap_dir)
        source = prepare_gap_file(notebook, gap_file, jobs / (stem + ".g"))
        gap = gaplib.find_gap(args.gap)
    except (JobError, gaplib.GapNotFound) as exc:
        jobs.mkdir(parents=True, exist_ok=True)
        log_path.write_text("==== diagonal job: %s ====\nerror: %s\n" % (stem, exc), encoding="utf-8")
        update(state="failed", finished=int(time.time()), seconds="0.0", exit=EXIT_NOT_STARTED, message=str(exc))
        print("error: %s" % exc, file=sys.stderr)
        return EXIT_NOT_STARTED

    version = gaplib.gap_version(gap)
    update(gap=version, source=source)
    started_text = status["started_text"]
    head = header_text(stem, source, gap, version, args.runner, started_text, args.timeout)
    with open(str(log_path), "wb", buffering=0) as handle:
        handle.write(head.encode("utf-8"))
    # The log is reopened in append mode: GAP and this process then both append to the same file.
    log = open(str(log_path), "ab", buffering=0)
    started = time.monotonic()
    update(state="running", pid=os.getpid())
    process: Optional[subprocess.Popen] = None
    outcome = "exited"
    try:
        if control.stop_signal is None:
            process = subprocess.Popen(
                gaplib.gap_command(gap, jobs / (stem + ".g")),
                stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT,
                start_new_session=True,
            )
            deadline = started + args.timeout if args.timeout > 0 else None
            while process.poll() is None:
                if control.stop_signal is not None:
                    outcome = "stopped"
                    break
                if deadline is not None and time.monotonic() >= deadline:
                    outcome = "timeout"
                    break
                try:
                    process.wait(timeout=0.2)
                except subprocess.TimeoutExpired:
                    pass
            if outcome != "exited":
                terminate_group(process)
        else:
            outcome = "stopped"
        seconds = time.monotonic() - started
        output = log_path.read_bytes()[len(head.encode("utf-8")):].decode("utf-8", "replace")
        returncode = process.returncode if process is not None else -1
        problems, passed, false_lines = judge(output, returncode, outcome == "timeout", args.timeout, args.min_checks)
        if outcome == "stopped":
            state, code = "stopped", EXIT_STOPPED
        elif problems:
            state, code = "failed", EXIT_FAILED
        else:
            state, code = "ok", EXIT_OK
        log.write(footer_text(state, version, seconds, passed, false_lines, problems).encode("utf-8"))
    except Exception:  # the log must tell what went wrong, whatever it was
        seconds = time.monotonic() - started
        if process is not None and process.poll() is None:
            terminate_group(process)
        message = traceback.format_exc()
        log.write(("\n==== internal error ====\n%s" % message).encode("utf-8"))
        update(state="failed", finished=int(time.time()), seconds="%.1f" % seconds, exit=EXIT_FAILED,
               message="internal error: " + message.strip().splitlines()[-1])
        log.close()
        return EXIT_FAILED
    log.close()
    if state == "stopped":
        message = "stopped on request"
    else:
        message = problems[0] if problems else ""
    update(state=state, finished=int(time.time()), seconds="%.1f" % seconds, checks=passed, false_lines=false_lines,
           problems=len(problems), exit=returncode, message=message)
    return code


def main(argv: List[str] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("name", help="notebook name: name, notebook/name.ipynb or gap/name.g")
    parser.add_argument("--gap", help="GAP executable (default: $GAP or `gap`)")
    parser.add_argument("--timeout", type=float, default=0.0,
                        help="seconds after which the run is stopped and counted as failed (default: 0 = no limit)")
    parser.add_argument("--min-checks", type=int, default=1,
                        help="minimum number of verification lines expected (default: 1)")
    parser.add_argument("--runner", default="native",
                        help="how the job was launched, recorded in the status file (default: native)")
    parser.add_argument("--jobs-dir", type=Path, default=Path("build/jobs"), help="directory of logs and status files")
    parser.add_argument("--notebook-dir", type=Path, default=Path("notebook"), help="directory of the notebooks")
    parser.add_argument("--gap-dir", type=Path, default=Path("gap"), help="directory of the .g files")
    args = parser.parse_args(argv)
    try:
        return run_job(args)
    except JobError as exc:
        print("error: %s" % exc, file=sys.stderr)
        return EXIT_NOT_STARTED


if __name__ == "__main__":
    # The job leaves the session (and the terminal) of the launcher, so that closing the terminal does not stop it.
    try:
        os.setsid()
    except OSError:
        pass
    sys.exit(main())
