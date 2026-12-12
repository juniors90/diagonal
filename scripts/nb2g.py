#!/usr/bin/env python3
"""Convert a GAP Jupyter notebook into a plain ``.g`` file.

Code cells are copied verbatim, in order. Markdown cells are written as ``##`` comment
blocks, so that the narrative is preserved next to the code. The output contains no
timestamps and no absolute paths: the same notebook always yields the same file, and the
generated files can therefore be committed and compared in continuous integration.

Usage::

    nb2g.py notebook/name.ipynb                  # the result is printed to standard output
    nb2g.py notebook/name.ipynb -o gap/name.g    # the result is written to a file
    nb2g.py notebook/name.ipynb -o gap/name.g --check   # fails if the file is outdated
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Dict, List

RULE = "#" * 77


def cell_source(cell: Dict) -> str:
    """Return the source of a cell as one string (nbformat stores a string or a list of lines)."""
    source = cell.get("source", "")
    return "".join(source) if isinstance(source, list) else source


def notebook_language(notebook: Dict) -> str:
    """Return the language declared by the notebook metadata, in lower case."""
    metadata = notebook.get("metadata", {})
    language = metadata.get("kernelspec", {}).get("language") or metadata.get("language_info", {}).get("name") or ""
    return language.lower()


def comment_block(text: str) -> List[str]:
    """Turn markdown text into ``##`` comment lines."""
    lines = []
    for line in text.splitlines():
        lines.append(("## " + line).rstrip())
    return lines


def convert(notebook: Dict, source_name: str, include_markdown: bool = True) -> str:
    """Return the ``.g`` text for a parsed notebook."""
    if notebook.get("nbformat", 0) < 4:
        raise ValueError("only nbformat 4 notebooks are supported")
    out: List[str] = [
        RULE,
        "##",
        "##  GENERATED FILE - DO NOT EDIT BY HAND.",
        "##  Source notebook: %s" % source_name,
        "##  The file is regenerated with `make gap` (scripts/nb2g.py).",
        "##",
        RULE,
        "",
    ]
    for number, cell in enumerate(notebook.get("cells", []), start=1):
        kind = cell.get("cell_type")
        text = cell_source(cell)
        if kind == "markdown":
            if not include_markdown or not text.strip():
                continue
            out += [RULE, "##  [cell %d, markdown]" % number, "##"] + comment_block(text) + [RULE, ""]
        elif kind == "code":
            if not text.strip():
                continue
            out += ["# --- [cell %d, code] ---" % number, text.rstrip("\n"), ""]
    return "\n".join(out).rstrip("\n") + "\n"


def main(argv: List[str] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("notebook", type=Path, help="input .ipynb file")
    parser.add_argument("-o", "--output", type=Path, help="output .g file (default: standard output)")
    parser.add_argument("--no-markdown", action="store_true", help="markdown cells are omitted")
    parser.add_argument("--check", action="store_true",
                        help="nothing is written; the exit status is 1 when --output is missing or outdated")
    parser.add_argument("--force", action="store_true", help="notebooks of other languages are accepted")
    args = parser.parse_args(argv)

    notebook = json.loads(args.notebook.read_text(encoding="utf-8"))
    language = notebook_language(notebook)
    if "gap" not in language and not args.force:
        print("error: %s is not a GAP notebook (language %r); use --force to override" % (args.notebook, language),
              file=sys.stderr)
        return 2

    text = convert(notebook, args.notebook.as_posix(), include_markdown=not args.no_markdown)

    if args.check:
        if args.output is None:
            print("error: --check requires --output", file=sys.stderr)
            return 2
        current = args.output.read_text(encoding="utf-8") if args.output.exists() else None
        if current != text:
            print("outdated: %s (run `make gap`)" % args.output, file=sys.stderr)
            return 1
        print("up to date: %s" % args.output)
        return 0

    if args.output is None:
        sys.stdout.write(text)
    else:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(text, encoding="utf-8")
        print("wrote %s (%d cells)" % (args.output, len(notebook.get("cells", []))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
