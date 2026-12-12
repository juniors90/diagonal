#!/usr/bin/env python3
"""Inspect LaTeX logs and fail on problems that must not remain in a finished document.

A log is rejected when it contains
  * LaTeX errors (lines starting with ``! ``) or a fatal-error notice,
  * undefined references or citations,
  * a request to rerun LaTeX (the cross-references have not converged).

Overfull and underfull boxes and the remaining warnings are only counted and reported.
When a PDF is given, its existence and page count are reported as well.

Usage::

    texlog.py build/tex/name.log [--pdf build/pdf/name.pdf] [--max-warnings N]
"""

from __future__ import annotations

import argparse
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import List, Optional

ERROR_LINE = re.compile(r"^! (.*)$")
FATAL = re.compile(r"(Fatal error occurred|Emergency stop)")
UNDEFINED = re.compile(r"(?:LaTeX|Package \w+) Warning: (Reference|Citation) [`'](.*?)'.*?undefined")
RERUN = re.compile(r"(Rerun to get|Label\(s\) may have changed)")
OVERFULL = re.compile(r"^Overfull \\[hv]box")
UNDERFULL = re.compile(r"^Underfull \\[hv]box")
WARNING = re.compile(r"(LaTeX|Package \w+|Class \w+) Warning:")


@dataclass
class LogReport:
    """Summary of one LaTeX log."""

    errors: List[str] = field(default_factory=list)
    undefined: List[str] = field(default_factory=list)
    rerun: bool = False
    overfull: int = 0
    underfull: int = 0
    warnings: int = 0

    @property
    def ok(self) -> bool:
        return not (self.errors or self.undefined or self.rerun)


def analyse(text: str) -> LogReport:
    """Analyse the text of a LaTeX log."""
    report = LogReport()
    for line in text.splitlines():
        match = ERROR_LINE.match(line)
        if match:
            report.errors.append(match.group(1).strip())
            continue
        if FATAL.search(line):
            report.errors.append(line.strip())
            continue
        match = UNDEFINED.search(line)
        if match:
            report.undefined.append("%s %s" % (match.group(1).lower(), match.group(2)))
            continue
        if RERUN.search(line):
            report.rerun = True
        if OVERFULL.match(line):
            report.overfull += 1
        elif UNDERFULL.match(line):
            report.underfull += 1
        elif WARNING.search(line):
            report.warnings += 1
    return report


def page_count(pdf: Path) -> Optional[int]:
    """Return the number of pages of a PDF using ``pdfinfo``, or None when unavailable."""
    tool = shutil.which("pdfinfo")
    if tool is None:
        return None
    output = subprocess.run([tool, str(pdf)], capture_output=True, text=True).stdout
    match = re.search(r"^Pages:\s+(\d+)", output, re.MULTILINE)
    return int(match.group(1)) if match else None


def main(argv: List[str] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("log", type=Path, help="LaTeX log file")
    parser.add_argument("--pdf", type=Path, help="the PDF that must have been produced")
    parser.add_argument("--max-warnings", type=int, default=None,
                        help="fail when more than this many warnings are found (default: unlimited)")
    args = parser.parse_args(argv)

    if not args.log.exists():
        print("FAILED: %s does not exist" % args.log, file=sys.stderr)
        return 1
    report = analyse(args.log.read_text(encoding="utf-8", errors="replace"))
    problems = []
    problems += ["error: %s" % e for e in report.errors[:10]]
    problems += ["undefined %s" % u for u in report.undefined[:10]]
    if report.rerun:
        problems.append("cross-references have not converged (LaTeX requested a rerun)")
    if args.max_warnings is not None and report.warnings > args.max_warnings:
        problems.append("%d warnings found (at most %d allowed)" % (report.warnings, args.max_warnings))

    pages = None
    if args.pdf is not None:
        if not args.pdf.exists() or args.pdf.stat().st_size == 0:
            problems.append("PDF %s was not produced" % args.pdf)
        else:
            pages = page_count(args.pdf)

    name = args.pdf if args.pdf is not None else args.log
    summary = "%d overfull, %d underfull, %d other warnings" % (report.overfull, report.underfull, report.warnings)
    if problems:
        print("== %s\n   FAILED (%s)" % (name, summary))
        for problem in problems:
            print("   - %s" % problem)
        return 1
    suffix = "" if pages is None else ", %d pages" % pages
    print("== %s\n   ok%s (%s)" % (name, suffix, summary))
    return 0


if __name__ == "__main__":
    sys.exit(main())
