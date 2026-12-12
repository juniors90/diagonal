#!/usr/bin/env python3
"""Inspect an executed notebook and fail when GAP reported an error in any cell.

The GAP Jupyter kernel does not make ``jupyter nbconvert --execute`` fail when GAP raises an
error: the message (``Error, ...``) is only written to the standard error stream of the cell.
This script therefore inspects the outputs of the executed notebook. A notebook is rejected when
  * a cell has an output of type ``error``,
  * the text of a cell output contains a line that signals a GAP error or syntax error
    (the patterns shared with ``gaprun.py``), or
  * fewer than ``--min-checks`` verification lines (lines ending with ``: true``) are found.

Usage::

    nbcheck.py [--min-checks N] build/exec/name.ipynb [...]
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Dict, List, Tuple

import gaplib


def cell_text(cell: Dict) -> str:
    """Return the text printed by a cell (stream outputs are concatenated, as they are chunked)."""
    parts = []
    for output in cell.get("outputs", []):
        if output.get("output_type") == "stream":
            parts.append("".join(output.get("text", [])))
        elif output.get("output_type") == "execute_result":
            parts.append("".join(output.get("data", {}).get("text/plain", [])) + "\n")
    return "".join(parts)


def analyse(notebook: Dict) -> Tuple[List[str], int, int]:
    """Return the list of problems, the number of passed checks and of lines ending with ``: false``."""
    problems: List[str] = []
    passed = failed = 0
    for number, cell in enumerate(notebook.get("cells", []), start=1):
        if cell.get("cell_type") != "code":
            continue
        for output in cell.get("outputs", []):
            if output.get("output_type") == "error":
                problems.append("cell %d: %s: %s" % (number, output.get("ename", "error"), output.get("evalue", "")))
        text = cell_text(cell)
        problems += ["cell %d: %s" % (number, line) for line in gaplib.detect_failures(text)]
        cell_passed, cell_failed = gaplib.count_checks(text)
        passed += cell_passed
        failed += cell_failed
    return problems, passed, failed


def main(argv: List[str] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("notebooks", nargs="+", type=Path, help="executed notebooks")
    parser.add_argument("--min-checks", type=int, default=1,
                        help="minimum number of verification lines per notebook (default: 1)")
    args = parser.parse_args(argv)

    status = 0
    for path in args.notebooks:
        problems, passed, failed = analyse(json.loads(path.read_text(encoding="utf-8")))
        if passed < args.min_checks:
            problems.append("only %d verification lines found (at least %d expected)" % (passed, args.min_checks))
        if problems:
            status = 1
            print("== %s\n   FAILED" % path)
            for problem in gaplib.unique(problems)[:10]:
                print("   - %s" % problem)
        else:
            note = "" if not failed else ", %d line(s) ending with ': false' (informational)" % failed
            print("   ok: %d checks passed%s" % (passed, note))
    return status


if __name__ == "__main__":
    sys.exit(main())
