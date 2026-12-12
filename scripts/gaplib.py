"""Shared helpers for running GAP from the project scripts.

The module is imported by ``gaprun.py`` and ``nbexec.py``. Only the Python standard
library is used, so that the scripts run unchanged inside the Docker image and on a
plain workstation.
"""

from __future__ import annotations

import os
import re
import shlex
import shutil
import subprocess
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import List, Optional, Sequence

# GAP terminates with status 0 after a syntax error, so the output is inspected as well.
# A line matching one of these patterns marks the run as failed.
FAILURE_PATTERNS = (
    re.compile(r"^Error[ ,]"),
    re.compile(r"^Syntax error"),
    re.compile(r"^Syntax warning"),
    re.compile(r"^Unbound global variable"),
)

# Lines produced by the ``Verify`` helper of the notebooks end with ": true".
CHECK_PASSED = re.compile(r"^\s*\S.*: true\s*$")
CHECK_FALSE = re.compile(r"^\s*\S.*: false\s*$")


class GapNotFound(RuntimeError):
    """Raised when no GAP executable can be located."""


@dataclass
class GapResult:
    """Outcome of one GAP run."""

    returncode: int
    stdout: str
    stderr: str
    seconds: float
    timed_out: bool = False
    failures: List[str] = field(default_factory=list)

    @property
    def ok(self) -> bool:
        return self.returncode == 0 and not self.timed_out and not self.failures

    @property
    def combined(self) -> str:
        return self.stdout + ("\n--- stderr ---\n" + self.stderr if self.stderr.strip() else "")


def find_gap(explicit: Optional[str] = None) -> str:
    """Return the GAP executable: the explicit argument, ``$GAP``, or ``gap`` on the PATH."""
    candidate = explicit or os.environ.get("GAP") or "gap"
    resolved = shutil.which(candidate)
    if resolved is None:
        raise GapNotFound(
            "GAP was not found (tried %r). Run inside the Docker image (make ...) or set $GAP." % candidate
        )
    return resolved


def extra_gap_args() -> List[str]:
    """Additional command-line options are read from ``$GAP_ARGS`` (for example ``-l ';/opt/pkgs'``)."""
    return shlex.split(os.environ.get("GAP_ARGS", ""))


def detect_failures(*texts: str) -> List[str]:
    """Return the lines of the given outputs that indicate a GAP error."""
    found: List[str] = []
    for text in texts:
        for line in text.splitlines():
            if any(pattern.search(line) for pattern in FAILURE_PATTERNS):
                found.append(line.strip())
    return found


def gap_command(gap: str, path: Path) -> List[str]:
    """Return the command line that runs a ``.g`` file in a fresh, non-interactive GAP session.

    ``--quitonbreak`` makes GAP exit with a non-zero status at the first runtime error
    instead of waiting in the break loop.
    """
    return [gap, "-q", "-b", "--quitonbreak", *extra_gap_args(), str(path)]


def run_gap_file(gap: str, path: Path, timeout: float = 900.0, cwd: Optional[Path] = None) -> GapResult:
    """Run a ``.g`` file in a fresh GAP session and report the outcome.

    Standard input is closed, so that GAP never waits for a terminal.
    """
    command = gap_command(gap, path)
    started = time.monotonic()
    try:
        done = subprocess.run(
            command,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
            cwd=str(cwd) if cwd else None,
        )
    except subprocess.TimeoutExpired as exc:
        out = exc.stdout.decode("utf-8", "replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        err = exc.stderr.decode("utf-8", "replace") if isinstance(exc.stderr, bytes) else (exc.stderr or "")
        return GapResult(-1, out, err, time.monotonic() - started, timed_out=True,
                         failures=["timeout after %.0f s" % timeout])
    result = GapResult(done.returncode, done.stdout, done.stderr, time.monotonic() - started)
    result.failures = detect_failures(done.stdout, done.stderr)
    if done.returncode != 0 and not result.failures:
        result.failures.append("GAP exited with status %d" % done.returncode)
    return result


def gap_version(gap: str) -> str:
    """Return the version string of the given GAP executable (for example ``4.16.1``)."""
    done = subprocess.run(
        [gap, "-q", "-b", *extra_gap_args()],
        input='Print(GAPInfo.Version, "\\n");\nQUIT;\n',
        capture_output=True,
        text=True,
        timeout=120,
    )
    lines = [line.strip() for line in done.stdout.splitlines() if line.strip()]
    return lines[-1] if lines else "unknown"


def package_version(gap: str, name: str) -> Optional["tuple[str, str]"]:
    """Return ``(version, installation path)`` of a GAP package after loading it, or None if it cannot be loaded."""
    program = (
        'if LoadPackage("%(n)s") = fail then Print("unavailable\\n");\n'
        'else Print(InstalledPackageVersion("%(n)s"), "\\t", PackageInfo("%(n)s")[1].InstallationPath, "\\n"); fi;\n'
        "QUIT;\n" % {"n": name}
    )
    done = subprocess.run([gap, "-q", "-b", *extra_gap_args()], input=program,
                          capture_output=True, text=True, timeout=300)
    lines = [line.strip() for line in done.stdout.splitlines() if line.strip()]
    if not lines or lines[-1] == "unavailable" or "\t" not in lines[-1]:
        return None
    version, path = lines[-1].split("\t", 1)
    return version, path


def count_checks(output: str) -> "tuple[int, int]":
    """Count the ``: true`` and ``: false`` lines printed by the notebooks."""
    passed = sum(1 for line in output.splitlines() if CHECK_PASSED.match(line))
    failed = sum(1 for line in output.splitlines() if CHECK_FALSE.match(line))
    return passed, failed


def write_log(directory: Path, name: str, content: str) -> Path:
    """Write the complete output of a run to ``directory/name`` and return the path."""
    directory.mkdir(parents=True, exist_ok=True)
    target = directory / name
    target.write_text(content, encoding="utf-8")
    return target


def format_seconds(value: float) -> str:
    return "%.1f s" % value


def unique(sequence: Sequence[str]) -> List[str]:
    """Return the items of a sequence without repetitions, in the original order."""
    seen = set()
    result = []
    for item in sequence:
        if item not in seen:
            seen.add(item)
            result.append(item)
    return result
