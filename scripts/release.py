#!/usr/bin/env python3
"""List what is still to be completed in the repository, and verify that a release is consistent.

Two commands are provided::

    release.py todo     # the placeholders and the TODO markers are listed (always exit status 0)
    release.py check    # the release is verified (exit status 1 when something is wrong)

``todo`` scans the text files of the project (the generated ``.g`` files, the notebooks, the
license, the build products and the private ``tex/`` directory are skipped) for

  * placeholders: ``YOUR-...``, ``USER/REPOSITORY`` and ``CHANGEME``, which must be replaced
    before a release;
  * markers: ``TODO``, ``FIXME`` and ``XXX``, which are only listed.

``check`` fails when

  * a placeholder is found anywhere;
  * ``CITATION.cff`` lacks one of the keys that GitHub needs, or its ``version`` or
    ``date-released`` do not agree with the newest released section of ``CHANGELOG.md``;
  * ``CHANGELOG.md`` is missing, has no ``[Unreleased]`` section, or has no released section.

A line that contains ``release-check: ignore`` (for example in an HTML comment) is never reported.

The released sections of the changelog are recognised in the style of "Keep a Changelog":
``## [1.0.0] - 2026-12-10`` (the brackets, a leading ``v``, and the separator are optional).

Only the Python standard library is used.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from typing import Dict, Iterator, List, Optional, Tuple

PLACEHOLDER = re.compile(r"YOUR-[A-Z][A-Z-]*|USER/REPOSITORY|CHANGEME")
MARKER = re.compile(r"\b(TODO|FIXME|XXX)\b")
# A line that contains this text is never reported (for example the line that documents a placeholder).
IGNORE = "release-check: ignore"

# Directories that are never scanned: build products, caches, version control, and the private notes.
SKIPPED_DIRECTORIES = {".git", "build", "tex", "__pycache__", ".ipynb_checkpoints", "node_modules", ".venv"}
# Generated or third-party files: the notebooks and the .g files are generated, the license is a standard text.
SKIPPED_SUFFIXES = {".ipynb", ".g", ".pdf", ".png", ".jpg", ".gif", ".zip", ".gz", ".lock"}
SKIPPED_NAMES = {"LICENSE"}
# The files that define the patterns above necessarily contain them.
SKIPPED_FILES = {"scripts/release.py", "tests/test_release.py"}

CITATION_KEYS = ("cff-version", "message", "title", "authors", "license", "version", "date-released",
                 "repository-code")
RELEASE_HEADING = re.compile(r"^##\s+\[?v?(\d+\.\d+\.\d+[0-9A-Za-z.+-]*)\]?\s*(?:[-–—(]\s*)?(\d{4}-\d{2}-\d{2})?")
UNRELEASED_HEADING = re.compile(r"^##\s+\[?unreleased\]?", re.IGNORECASE)


def project_files(root: Path) -> Iterator[Path]:
    """Yield the text files of the project that are scanned, in a stable order."""
    for path in sorted(root.rglob("*")):
        relative = path.relative_to(root)
        if not path.is_file() or any(part in SKIPPED_DIRECTORIES for part in relative.parts[:-1]):
            continue
        if path.suffix in SKIPPED_SUFFIXES or path.name in SKIPPED_NAMES or relative.as_posix() in SKIPPED_FILES:
            continue
        yield path


def scan(root: Path) -> Tuple[List[Tuple[str, int, str]], List[Tuple[str, int, str]]]:
    """Return ``(placeholders, markers)``: lists of ``(file, line number, text of the line)``."""
    placeholders: List[Tuple[str, int, str]] = []
    markers: List[Tuple[str, int, str]] = []
    for path in project_files(root):
        try:
            text = path.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        name = path.relative_to(root).as_posix()
        for number, line in enumerate(text.splitlines(), 1):
            if IGNORE in line:
                continue
            if PLACEHOLDER.search(line):
                placeholders.append((name, number, line.strip()))
            elif MARKER.search(line):
                markers.append((name, number, line.strip()))
    return placeholders, markers


def citation_fields(text: str) -> Dict[str, str]:
    """Return the top-level ``key: value`` pairs of a CITATION.cff (values without quotes and comments)."""
    fields: Dict[str, str] = {}
    for line in text.splitlines():
        found = re.match(r"^([A-Za-z][A-Za-z0-9-]*):\s*(.*?)\s*$", line)
        if found:
            value = re.sub(r"\s+#.*$", "", found.group(2)).strip()
            fields[found.group(1)] = value.strip("\"'")
    return fields


def released_versions(changelog: str) -> List[Tuple[str, Optional[str]]]:
    """Return ``(version, date)`` of every released section of a changelog, newest first as written."""
    found = []
    for line in changelog.splitlines():
        if UNRELEASED_HEADING.match(line):
            continue
        heading = RELEASE_HEADING.match(line)
        if heading:
            found.append((heading.group(1), heading.group(2)))
    return found


def check(root: Path) -> List[str]:
    """Return the problems that keep the project from being released (an empty list means: ready)."""
    problems: List[str] = []
    placeholders, _ = scan(root)
    for name, number, line in placeholders:
        problems.append("%s:%d: placeholder to be replaced: %s" % (name, number, line))

    citation_path = root / "CITATION.cff"
    fields: Dict[str, str] = {}
    if not citation_path.is_file():
        problems.append("CITATION.cff is missing")
    else:
        fields = citation_fields(citation_path.read_text(encoding="utf-8"))
        for key in CITATION_KEYS:
            if key not in fields or (key != "authors" and not fields[key]):
                problems.append("CITATION.cff: the key '%s' is missing or empty" % key)

    changelog_path = root / "CHANGELOG.md"
    if not changelog_path.is_file():
        problems.append("CHANGELOG.md is missing")
        return problems
    changelog = changelog_path.read_text(encoding="utf-8")
    if not any(UNRELEASED_HEADING.match(line) for line in changelog.splitlines()):
        problems.append("CHANGELOG.md: there is no '## [Unreleased]' section for the next changes")
    released = released_versions(changelog)
    if not released:
        problems.append("CHANGELOG.md: no released section was found (expected a heading such as "
                        "'## [1.0.0] - 2026-12-10')")
    elif fields:
        version, date = released[0]
        if fields.get("version") and fields["version"] != version:
            problems.append("CITATION.cff has version %s, but the newest section of CHANGELOG.md is %s"
                            % (fields["version"], version))
        if date and fields.get("date-released") and fields["date-released"] != date:
            problems.append("CITATION.cff has date-released %s, but the section %s of CHANGELOG.md is dated %s"
                            % (fields["date-released"], version, date))
    return problems


def cmd_todo(root: Path) -> int:
    placeholders, markers = scan(root)
    if placeholders:
        print("Placeholders (they must be replaced before a release):")
        for name, number, line in placeholders:
            print("  %s:%d: %s" % (name, number, line))
    if markers:
        print("Markers:")
        for name, number, line in markers:
            print("  %s:%d: %s" % (name, number, line))
    if not placeholders and not markers:
        print("nothing is pending: no placeholders and no TODO markers were found")
    return 0


def cmd_check(root: Path) -> int:
    problems = check(root)
    for problem in problems:
        print("  - " + problem)
    if problems:
        print("release check FAILED (%d problem%s)" % (len(problems), "" if len(problems) == 1 else "s"))
        return 1
    print("release check passed: no placeholders; CITATION.cff and CHANGELOG.md agree")
    return 0


def main(argv: Optional[List[str]] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("command", choices=("todo", "check"), help="what to do (see the module documentation)")
    parser.add_argument("--root", default=".", help="the project directory (default: the current directory)")
    args = parser.parse_args(argv)
    root = Path(args.root).resolve()
    return cmd_todo(root) if args.command == "todo" else cmd_check(root)


if __name__ == "__main__":
    sys.exit(main())