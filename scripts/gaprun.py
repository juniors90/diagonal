#!/usr/bin/env python3
"""Run ``.g`` files in GAP and verify that they complete without errors.

Every file is executed in a fresh GAP session. A run is accepted when GAP exits with
status 0, when no GAP error or syntax message appears in the output, and when at least
``--min-checks`` verification lines (lines ending with ``: true``, as printed by the
``Verify`` helper of the notebooks) were printed. The complete output of each run is
stored in ``--log-dir``.

Usage::

    gaprun.py gap/name.g [gap/other.g ...]
    gaprun.py --min-checks 10 gap/name.g
    gaprun.py --version
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import List

import gaplib


def main(argv: List[str] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="*", type=Path, help=".g files to run")
    parser.add_argument("--gap", help="GAP executable (default: $GAP or `gap`)")
    parser.add_argument("--timeout", type=float, default=900.0, help="timeout per file, in seconds (default: 900)")
    parser.add_argument("--log-dir", type=Path, default=Path("build/logs"), help="directory for the output logs")
    parser.add_argument("--min-checks", type=int, default=1,
                        help="minimum number of verification lines per file (default: 1)")
    parser.add_argument("--version", action="store_true",
                        help="the versions of GAP and of the required packages are printed and nothing is run")
    parser.add_argument("--package", action="append", default=None, metavar="NAME",
                        help="GAP package reported by --version (default: GBNP; may be repeated)")
    args = parser.parse_args(argv)

    try:
        gap = gaplib.find_gap(args.gap)
    except gaplib.GapNotFound as exc:
        print("error: %s" % exc, file=sys.stderr)
        return 2

    version = gaplib.gap_version(gap)
    if args.version:
        print("GAP %s (%s)" % (version, gap))
        for name in args.package or ["GBNP"]:
            found = gaplib.package_version(gap, name)
            print("%s %s (%s)" % (name, found[0], found[1]) if found else "%s: not available" % name)
        return 0
    if not args.files:
        parser.error("no input files")

    failed = 0
    for path in args.files:
        if not path.exists():
            print("== %s\n   FAILED: file not found" % path)
            failed += 1
            continue
        result = gaplib.run_gap_file(gap, path, timeout=args.timeout)
        log = gaplib.write_log(args.log_dir, path.stem + ".log", result.combined)
        passed, false_lines = gaplib.count_checks(result.stdout)
        problems = list(result.failures)
        if passed < args.min_checks:
            problems.append("only %d verification lines found (at least %d expected)" % (passed, args.min_checks))
        print("== %s" % path)
        if problems:
            failed += 1
            print("   FAILED with GAP %s after %s" % (version, gaplib.format_seconds(result.seconds)))
            for line in gaplib.unique(problems)[:10]:
                print("   - %s" % line)
            tail = result.combined.strip().splitlines()[-15:]
            print("   last lines of the output (full log: %s):" % log)
            for line in tail:
                print("   | %s" % line)
        else:
            note = "" if not false_lines else ", %d line(s) ending with ': false' (informational)" % false_lines
            print("   ok: GAP %s, %s, %d checks passed%s" % (version, gaplib.format_seconds(result.seconds), passed, note))
    if failed:
        print("\n%d of %d file(s) failed" % (failed, len(args.files)), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
