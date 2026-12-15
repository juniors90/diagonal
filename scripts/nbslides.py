#!/usr/bin/env python3
"""Turn a notebook into an oral presentation (reveal.js slides).

By default the script never touches the original notebook. It writes a COPY in which
every cell gets a ``metadata.slideshow.slide_type`` and, with ``--html``, exports that
copy to a self-contained reveal.js page with ``jupyter nbconvert --to slides``.

With ``--init`` the proposed slide types are written into the notebook itself (only the
``slideshow`` metadata of the cells that had none changes), so that the live slideshow of
Jupyter (RISE, Alt+R) starts from a sensible layout that is then edited by hand.

Slide layout (reveal.js terminology):

* a markdown cell whose first line is ``#`` or ``##`` starts a new SLIDE
  (the next column, reached with the right arrow);
* a markdown cell whose first line is ``###`` (or deeper) starts a SUB-SLIDE
  (the same column, reached with the down arrow);
* mode ``pairs`` (default): a text cell and the code cell right after it share
  one slide; any other code cell gets its own sub-slide;
* mode ``cells``: every cell gets its own sub-slide;
* ``--skip-sections 5,6`` hides whole sections (those whose heading starts with
  ``5.`` or ``6.``), for example the setup of the notebook;
* a slide type that was set by hand (Property Inspector in JupyterLab) is kept,
  unless ``--overwrite`` is given.

Examples:
    python scripts/nbslides.py notebook/foo.ipynb
    python scripts/nbslides.py notebook/foo.ipynb --skip-sections 5,6 --html
"""

from __future__ import annotations

import argparse
import copy
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HEADING = re.compile(r"^\s*(#{1,6})\s+(.*\S)\s*$")
SECTION_NUMBER = re.compile(r"^(\d+)[.)]\s")
DEFAULT_OUT_DIR = "slides"
# The colours of GAP code follow the default themes of Visual Studio Code (Dark+ and Light+).
CONTROL = {"break", "continue", "do", "elif", "else", "fi", "for", "if", "in", "od", "quit",
           "QUIT", "repeat", "return", "then", "until", "while"}
STORAGE = {"atomic", "end", "function", "local", "rec", "readonly", "readwrite"}
PALETTE = {
    "dark": {"gk": "#c586c0", "gst": "#569cd6", "gcn": "#569cd6", "gf": "#dcdcaa",
             "gv": "#9cdcfe", "gs": "#ce9178", "gc": "#6a9955", "gn": "#b5cea8",
             "gb0": "#ffd700", "gb1": "#da70d6", "gb2": "#179fff",
             "o": "#d4d4d4", "ow": "#d4d4d4"},
    "light": {"gk": "#af00db", "gst": "#0000ff", "gcn": "#0000ff", "gf": "#795e26",
              "gv": "#001080", "gs": "#a31515", "gc": "#008000", "gn": "#098658",
              "gb0": "#0431fa", "gb1": "#319331", "gb2": "#7b3814",
              "o": "#000000", "ow": "#000000"},
}
GAP_BLOCK = re.compile(r'(<div class="highlight hl-gap"><pre>)(.*?)(</pre>)', re.S)
SPAN = re.compile(r'<span class="(\w+)">(.*?)</span>', re.S)
NUMBER = re.compile(r"^\d+(\.\d+)?([eE][+-]?\d+)?$")
CALL = re.compile(r'^<span class="p">\(</span>')
DEFINITION = re.compile(r'^ <span class="o">:=</span> <span class="k">function</span>')


def recolor_block(block: str) -> str:
    """Give the tokens of one GAP code cell the classes of the palette above."""
    out, depth, last = [], 0, 0
    for match in SPAN.finditer(block):
        css, text = match.group(1), match.group(2)
        rest = block[match.end():]
        new = None
        if css in ("c", "c1", "cm"):
            new = "gc"
        elif css in ("s", "s1", "s2", "sd"):
            new = "gs"
        elif css == "k":
            new = "gk" if text in CONTROL else "gst" if text in STORAGE else None
        elif css == "no":
            new = "gcn"
        elif css in ("nv", "n", "nb", "nf"):
            if NUMBER.match(text):
                new = "gn"
            elif CALL.match(rest) or DEFINITION.match(rest):
                new = "gf"
            else:
                new = "gv"
        elif css == "p" and text in "([{":
            new = "gb%d" % (depth % 3)
            depth += 1
        elif css == "p" and text in ")]}":
            depth = max(0, depth - 1)
            new = "gb%d" % (depth % 3)
        out.append(block[last:match.start()])
        out.append('<span class="%s">%s</span>' % (new, text) if new else match.group(0))
        last = match.end()
    out.append(block[last:])
    return "".join(out)


def recolor_gap(html: str, mode: str) -> str:
    """Recolor every GAP code cell of the exported page and add the style sheet."""
    html = GAP_BLOCK.sub(lambda m: m.group(1) + recolor_block(m.group(2)) + m.group(3), html)
    rules = "".join(".highlight .%s{color:%s}" % item for item in PALETTE[mode].items())
    if mode == "dark":  # a calmer code box: darker, a faint border, light grey text
        rules += (".jp-Notebook, body {--jp-cell-editor-background:#181818;"
                  "--jp-cell-editor-border-color:#2b2b2b;--jp-cell-editor-box-shadow:none}"
                  ".highlight pre, .highlight{color:#d4d4d4}")
    return html.replace("</head>", "<style>" + rules + "</style></head>", 1)


VENDOR_URLS = {
    "https://cdnjs.cloudflare.com/ajax/libs/require.js/2.1.10/require.min.js":
        "vendor/require.js",
    "https://cdnjs.cloudflare.com/ajax/libs/jquery/2.0.3/jquery.min.js":
        "vendor/jquery.min.js",
}


def cell_text(cell: dict) -> str:
    """Return the source of a cell as one string."""
    source = cell.get("source", "")
    return "".join(source) if isinstance(source, list) else source


def heading_of(cell: dict):
    """Return ``(level, text)`` if a markdown cell starts with a heading."""
    if cell.get("cell_type") != "markdown":
        return None
    for line in cell_text(cell).splitlines():
        if line.strip():
            match = HEADING.match(line)
            return (len(match.group(1)), match.group(2)) if match else None
    return None


def is_heading_only(cell: dict) -> bool:
    """True for a markdown cell that holds nothing but a heading line."""
    lines = [ln for ln in cell_text(cell).splitlines() if ln.strip()]
    return len(lines) == 1 and heading_of(cell) is not None


def sections_to_skip(cells: list, numbers: set) -> set:
    """Indices of the cells that belong to the sections to hide."""
    skipped: set = set()
    found: set = set()
    current_level = None
    for index, cell in enumerate(cells):
        head = heading_of(cell)
        if head is not None:
            level, text = head
            match = SECTION_NUMBER.match(text)
            if current_level is not None and level <= current_level:
                current_level = None
            if current_level is None and match and int(match.group(1)) in numbers:
                current_level = level
                found.add(int(match.group(1)))
        if current_level is not None:
            skipped.add(index)
    missing = numbers - found
    if missing:
        raise SystemExit(
            "error: no section heading starts with "
            + ", ".join(f"{n}." for n in sorted(missing))
        )
    return skipped


def plan_slide_types(cells: list, mode: str, skip: set, overwrite: bool) -> list:
    """Return one slide type per cell."""
    types = []
    previous = None  # kind of the previous visible cell: heading / text / code
    started = False  # has the first visible slide been opened?
    for index, cell in enumerate(cells):
        if index in skip:
            types.append("skip")
            continue
        head = heading_of(cell)
        is_code = cell.get("cell_type") == "code"
        if head is not None:
            slide_type = "slide" if head[0] <= 2 else "subslide"
            kind = "heading" if is_heading_only(cell) else "text"
        elif is_code:
            kind = "code"
            if mode == "pairs" and previous in ("heading", "text"):
                slide_type = "-"
            else:
                slide_type = "subslide"
        else:
            kind = "text"
            slide_type = "-" if (mode == "pairs" and previous == "heading") else "subslide"
        manual = cell.get("metadata", {}).get("slideshow", {}).get("slide_type")
        if manual and not overwrite:
            slide_type = manual
        if not started and slide_type in ("-", "subslide", "fragment"):
            slide_type = "slide"
        if slide_type not in ("notes", "skip"):
            started = True
        types.append(slide_type)
        previous = kind
    return types


def build_copy(nb: dict, mode: str, skip_numbers: set, overwrite: bool) -> dict:
    """Return a deep copy of the notebook with slide types assigned."""
    result = copy.deepcopy(nb)
    cells = result["cells"]
    skip = sections_to_skip(cells, skip_numbers) if skip_numbers else set()
    for cell, slide_type in zip(cells, plan_slide_types(cells, mode, skip, overwrite)):
        cell.setdefault("metadata", {})["slideshow"] = {"slide_type": slide_type}
    return result


def summary(nb: dict) -> dict:
    """Count how many cells got each slide type."""
    counts: dict = {}
    for cell in nb["cells"]:
        slide_type = cell["metadata"]["slideshow"]["slide_type"]
        counts[slide_type] = counts.get(slide_type, 0) + 1
    return counts


PREVIEW_WIDTH = 64


def preview_of(cell: dict) -> str:
    """First non-empty line of a cell, shortened, for the slide outline."""
    first = next((ln.strip() for ln in cell_text(cell).splitlines() if ln.strip()), "")
    if cell.get("cell_type") == "code":
        first = "(code) " + first
    if len(first) > PREVIEW_WIDTH:
        first = first[: PREVIEW_WIDTH - 3] + "..."
    return first


def outline(nb: dict) -> list:
    """List the slides as reveal.js numbers them: ``h.v`` (column, row inside the column).

    Returns ``(number, cell_number, kind, preview, extra_cells)`` tuples, where
    ``cell_number`` counts the cells of the notebook from 1 and ``extra_cells`` is how many
    further cells (slide type ``-`` or ``fragment``) are shown on the same slide.
    """
    rows: list = []  # [h, v, cell_number, kind, preview, extra]
    for index, cell in enumerate(nb["cells"]):
        slide_type = cell["metadata"]["slideshow"]["slide_type"]
        if slide_type in ("skip", "notes"):
            continue
        if slide_type in ("slide", "subslide") or not rows:
            if slide_type == "slide" or not rows:
                h, v = (rows[-1][0] + 1 if rows else 1), 1
            else:
                h, v = rows[-1][0], rows[-1][1] + 1
            rows.append([h, v, index + 1, slide_type, preview_of(cell), 0])
        else:
            rows[-1][5] += 1
    return [(f"{h}.{v}", cell_number, kind, text, extra)
            for h, v, cell_number, kind, text, extra in rows]


def format_outline(nb: dict) -> str:
    """The outline as text: one line per slide, plus the number of hidden cells."""
    lines = ["slide  cell  first line of the cell",
             "-----  ----  ----------------------"]
    for number, cell_number, kind, text, extra in outline(nb):
        more = f"  (+{extra} cells)" if extra else ""
        indent = "" if kind == "slide" else "  "
        lines.append(f"{number:<6} {cell_number:>4}  {indent}{text}{more}")
    hidden = sum(1 for c in nb["cells"]
                 if c["metadata"]["slideshow"]["slide_type"] in ("skip", "notes"))
    if hidden:
        lines.append(f"({hidden} cells are hidden: slide type skip or notes)")
    return "\n".join(lines)


def assets_dir():
    """The folder with the offline copies of reveal.js, MathJax and the vendor scripts."""
    candidates = []
    if os.environ.get("DIAGONAL_SLIDES_ASSETS"):
        candidates.append(Path(os.environ["DIAGONAL_SLIDES_ASSETS"]))
    candidates.append(Path(sys.prefix) / "share" / "diagonal" / "slides-assets")
    for folder in candidates:
        if (folder / "reveal.js" / "dist" / "reveal.js").is_file():
            return folder
    return None


def ensure_assets(out_dir: Path) -> None:
    """Copy the offline assets next to the output, unless they are already there."""
    source = assets_dir()
    if source is None:
        return
    for name in ("reveal.js", "mathjax", "vendor"):
        if (source / name).is_dir() and not (out_dir / name).exists():
            shutil.copytree(source / name, out_dir / name)
            print("copied the offline", name, "to", out_dir / name)


def export_html(copy_path: Path, out_dir: Path, theme: str, width: int, height: int):
    """Run ``jupyter nbconvert --to slides`` and return the html path."""
    command = [
        sys.executable, "-m", "jupyter", "nbconvert", "--to", "slides",
        str(copy_path), "--output-dir", str(out_dir),
        "--theme", "dark" if theme == "night" else "light",
        f"--SlidesExporter.reveal_theme={theme}",
        "--SlidesExporter.reveal_transition=none",
        "--SlidesExporter.reveal_scroll=True",
        "--SlidesExporter.reveal_number=h.v",
        f"--SlidesExporter.reveal_width={width}",
        f"--SlidesExporter.reveal_height={height}",
    ]
    ensure_assets(out_dir)
    reveal = out_dir / "reveal.js"
    if (reveal / "dist" / "reveal.js").is_file():
        command.append("--SlidesExporter.reveal_url_prefix=reveal.js")
        print("using the local copy of reveal.js:", reveal)
    else:
        print("warning: no local reveal.js next to the output; the page loads it "
              "from the internet (put a copy in", reveal, "to work offline)")
    mathjax = out_dir / "mathjax" / "MathJax.js"
    if mathjax.is_file():
        command.append(
            "--SlidesExporter.mathjax_url=mathjax/MathJax.js"
            "?config=TeX-AMS_CHTML-full,Safe"
        )
        print("using the local copy of MathJax:", mathjax.parent)
    else:
        print("warning: no local MathJax; formulas are loaded from the internet")
    subprocess.run(command, check=True)
    html = out_dir / (copy_path.stem + ".slides.html")
    use_local_vendor(html, out_dir)
    text = html.read_text(encoding="utf-8")
    html.write_text(recolor_gap(text, "dark" if theme == "night" else "light"),
                    encoding="utf-8")
    return html


def use_local_vendor(html: Path, out_dir: Path) -> None:
    """Point require.js and jQuery to local copies, when they exist."""
    text = html.read_text(encoding="utf-8")
    for url, local in VENDOR_URLS.items():
        if (out_dir / local).is_file():
            text = text.replace(url, local)
        else:
            print("warning: missing", out_dir / local, "- loaded from the internet")
    html.write_text(text, encoding="utf-8")


def parse_args(argv=None):
    parser = argparse.ArgumentParser(
        description="Assign reveal.js slide types to a copy of a notebook."
    )
    parser.add_argument("notebook", type=Path, help="input .ipynb (left untouched)")
    parser.add_argument("-o", "--out-dir", type=Path, default=Path(DEFAULT_OUT_DIR),
                        help=f"output directory (default: {DEFAULT_OUT_DIR}/)")
    parser.add_argument("--mode", choices=("pairs", "cells"), default="pairs",
                        help="pairs: text+code share a slide; cells: one cell per slide")
    parser.add_argument("--skip-sections", default="",
                        help="comma separated section numbers to hide, e.g. 5,6")
    parser.add_argument("--overwrite", action="store_true",
                        help="ignore slide types that were set by hand")
    parser.add_argument("--init", action="store_true",
                        help="write the proposed slide types into the notebook itself "
                             "(cells that already have one are kept) and stop")
    parser.add_argument("--html", action="store_true",
                        help="also export the reveal.js page")
    parser.add_argument("--theme", default="night",
                        help="reveal.js theme (night, black, white, serif, ...)")
    parser.add_argument("--width", type=int, default=1280)
    parser.add_argument("--height", type=int, default=800)
    return parser.parse_args(argv)


def dump_notebook(nb: dict) -> str:
    """The text of a notebook as Jupyter writes it (sorted keys, indent 1), to keep diffs small."""
    return json.dumps(nb, ensure_ascii=False, indent=1, sort_keys=True) + "\n"


def init_notebook(path: Path, original: dict, sliced: dict) -> int:
    """Write the slide types of ``sliced`` into the notebook file itself."""
    before = path.read_text(encoding="utf-8")
    if dump_notebook(original) != before:
        print("note: the file is not formatted as Jupyter writes it; saving it once in that format")
    changed = sum(
        1 for old, new in zip(original["cells"], sliced["cells"])
        if old.get("metadata", {}).get("slideshow") != new["metadata"]["slideshow"]
    )
    path.write_text(dump_notebook(sliced), encoding="utf-8")
    print(f"wrote the slide types of {changed} cells into {path}")
    print()
    print(format_outline(sliced))
    print()
    print("Next: open the notebook in JupyterLab, press Alt+R to see the slideshow, and edit")
    print("the types with Shift+I (slide), Shift+B (sub-slide), Shift+G (fragment), Shift+K (skip).")
    return 0


def main(argv=None) -> int:
    args = parse_args(argv)
    if not args.notebook.is_file():
        print(f"error: {args.notebook} not found", file=sys.stderr)
        return 2
    numbers = {int(n) for n in args.skip_sections.split(",") if n.strip()}
    nb = json.loads(args.notebook.read_text(encoding="utf-8"))
    sliced = build_copy(nb, args.mode, numbers, args.overwrite)
    if args.init:
        return init_notebook(args.notebook, nb, sliced)
    args.out_dir.mkdir(parents=True, exist_ok=True)
    copy_path = args.out_dir / (args.notebook.stem + "_deck.ipynb")
    copy_path.write_text(json.dumps(sliced, ensure_ascii=False, indent=1) + "\n",
                         encoding="utf-8")
    counts = summary(sliced)
    print("wrote", copy_path)
    print("slide types:", ", ".join(f"{k}={v}" for k, v in sorted(counts.items())))
    text = format_outline(sliced)
    outline_path = args.out_dir / (args.notebook.stem + "_outline.txt")
    outline_path.write_text(text + "\n", encoding="utf-8")
    print()
    print(text)
    print()
    print("wrote", outline_path)
    if args.html:
        html = export_html(copy_path, args.out_dir, args.theme, args.width, args.height)
        print("wrote", html)
    return 0


if __name__ == "__main__":
    sys.exit(main())
