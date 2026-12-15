#!/usr/bin/env python3
"""Execute a GAP notebook and store the real outputs in it.

All code cells are run, in order, in one GAP session (as a Jupyter kernel would do). The
output printed by each cell is captured and written into the ``outputs`` field of that
cell. The sources of the cells are never modified. The version of GAP that produced the
outputs is recorded in ``metadata.language_info.version``.

A cell whose stored output is rich (an HTML table drawn by SQG_Table in Jupyter) keeps that output
as long as its plain-text version is exactly what GAP prints for the cell outside Jupyter; otherwise
the output is replaced by the printed text.

If any cell fails, the notebook is left untouched and the status is 1.

Usage::

    nbexec.py notebook/name.ipynb            # outputs are refreshed in place
    nbexec.py notebook/name.ipynb --check    # the stored outputs are compared, nothing is written
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import tempfile
from pathlib import Path
from typing import Dict, List, Tuple

import gaplib
from nb2g import cell_source

VERSION_MARK = "@@@VERSION@@@"


def build_driver(notebook: Dict) -> Tuple[str, List[int]]:
    """Return the text of a ``.g`` driver and the indices of the code cells it contains.

    A marker is printed before each code cell so that the output can be split afterwards.
    """
    parts = ['Print("\\n%s ", GAPInfo.Version, "\\n");;' % VERSION_MARK]
    indices = []
    for index, cell in enumerate(notebook["cells"]):
        if cell.get("cell_type") != "code":
            continue
        indices.append(index)
        parts.append('Print("\\n@@@CELL %d@@@\\n");;' % index)
        parts.append(cell_source(cell).rstrip("\n"))
    parts.append('Print("\\n@@@END@@@\\n");;')
    return "\n".join(parts) + "\n", indices


def split_output(text: str) -> Tuple[str, Dict[int, str]]:
    """Split the driver output into the GAP version and one text per cell index."""
    match = re.search(re.escape(VERSION_MARK) + r" (\S+)", text)
    version = match.group(1) if match else "unknown"
    body = text.split("\n@@@END@@@\n")[0] if "\n@@@END@@@\n" in text else text
    pieces = re.split(r"\n@@@CELL (\d+)@@@\n", body)
    chunks = {}
    for position in range(1, len(pieces), 2):
        chunks[int(pieces[position])] = pieces[position + 1]
    return version, chunks


def stream_output(text: str) -> List[Dict]:
    """Return the nbformat ``outputs`` list for the text printed by one cell."""
    if not text:
        return []
    return [{"name": "stdout", "output_type": "stream", "text": text.splitlines(keepends=True)}]


def output_text(output: Dict) -> str:
    """Return the text of one stored output.

    A stream is its text. A rich output (it has a ``text/html`` representation, like the tables of
    SQG_Table) counts through its ``text/plain`` version, which is what the same cell prints when
    there is no Jupyter. Every other output (the value of an assignment, for example) is ignored.
    """
    if output.get("output_type") == "stream":
        return "".join(output.get("text", ""))
    data = output.get("data", {})
    if "text/html" in data:
        return "".join(data.get("text/plain", "")) + "\n"
    return ""


def cell_outputs_text(cell: Dict) -> str:
    """Return the concatenated text of the stored outputs of a code cell."""
    return "".join(output_text(o) for o in cell.get("outputs", []))


def has_rich_output(cell: Dict) -> bool:
    return any("text/html" in o.get("data", {}) for o in cell.get("outputs", []))


def execute(notebook: Dict, gap: str, timeout: float) -> Tuple[Dict, str, gaplib.GapResult]:
    """Run the notebook and return the updated notebook, the GAP version and the raw result."""
    driver, indices = build_driver(notebook)
    with tempfile.TemporaryDirectory(prefix="nbexec-") as folder:
        path = Path(folder) / "driver.g"
        path.write_text(driver, encoding="utf-8")
        result = gaplib.run_gap_file(gap, path, timeout=timeout)
    if not result.ok or "@@@END@@@" not in result.stdout:
        return notebook, "unknown", result
    version, chunks = split_output(result.stdout)
    updated = json.loads(json.dumps(notebook))
    count = 0
    for index in indices:
        count += 1
        cell = updated["cells"][index]
        cell["execution_count"] = count
        fresh = chunks.get(index, "")
        if has_rich_output(cell) and cell_outputs_text(cell) == fresh:
            # The stored HTML still agrees with what GAP prints: it is kept.
            for output in cell["outputs"]:
                if "execution_count" in output:
                    output["execution_count"] = count
        else:
            cell["outputs"] = stream_output(fresh)
    updated.setdefault("metadata", {}).setdefault("language_info", {})["version"] = version
    return updated, version, result


def dump(notebook: Dict) -> str:
    """Serialise a notebook in the layout used by nbformat (indent 1, final newline)."""
    return json.dumps(notebook, indent=1, ensure_ascii=False) + "\n"


def outputs_text(notebook: Dict) -> Dict[int, str]:
    """Return the concatenated text of the outputs of every code cell, indexed by cell position."""
    result = {}
    for index, cell in enumerate(notebook["cells"]):
        if cell.get("cell_type") == "code":
            result[index] = cell_outputs_text(cell)
    return result


def main(argv: List[str] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("notebook", type=Path)
    parser.add_argument("-o", "--output", type=Path, help="write the result here instead of in place")
    parser.add_argument("--check", action="store_true", help="compare the stored outputs with a fresh run")
    parser.add_argument("--gap", help="GAP executable (default: $GAP or `gap`)")
    parser.add_argument("--timeout", type=float, default=900.0)
    parser.add_argument("--log-dir", type=Path, default=Path("build/logs"))
    args = parser.parse_args(argv)

    try:
        gap = gaplib.find_gap(args.gap)
    except gaplib.GapNotFound as exc:
        print("error: %s" % exc, file=sys.stderr)
        return 2

    notebook = json.loads(args.notebook.read_text(encoding="utf-8"))
    updated, version, result = execute(notebook, gap, args.timeout)
    gaplib.write_log(args.log_dir, args.notebook.stem + ".exec.log", result.combined)
    if not result.ok or updated is notebook:
        print("FAILED: %s was not executed successfully with GAP (log: %s)"
              % (args.notebook, args.log_dir / (args.notebook.stem + ".exec.log")), file=sys.stderr)
        for line in gaplib.unique(result.failures)[:10]:
            print("  - %s" % line, file=sys.stderr)
        return 1

    if args.check:
        old, new = outputs_text(notebook), outputs_text(updated)
        different = [index + 1 for index in sorted(new) if old.get(index, "") != new[index]]
        if different:
            print("outputs differ from a fresh run with GAP %s in cell(s): %s" % (version, ", ".join(map(str, different))))
            print("run `make execute` to refresh them")
            return 1
        print("outputs are consistent with a fresh run with GAP %s" % version)
        return 0

    target = args.output or args.notebook
    target.write_text(dump(updated), encoding="utf-8")
    cells = sum(1 for c in updated["cells"] if c.get("cell_type") == "code")
    print("wrote %s: %d code cells executed with GAP %s" % (target, cells, version))
    return 0


if __name__ == "__main__":
    sys.exit(main())
