#!/usr/bin/env python3
"""Put the dark theme, the GAP highlighter and the live slideshow (RISE) into the Docker image.

Run it from the root of the repository, after unzipping the package:

    python3 jupyter-extras/apply.py

It edits, in place and idempotently (running it twice changes nothing; running it on a
repository where an earlier version of this package was applied updates it):

* scripts/docker/requirements.txt  adds jupyterlab_rise (and drops jupyterlab-deck);
* scripts/docker/requirements.lock adds the pinned jupyterlab_rise and jupyterlab-mathjax3
                                   (and drops jupyterlab-deck and jupyterlab_fonts);
* Dockerfile                       installs the GAP highlighter wheel, the default settings
                                   (dark theme, RISE, shortcuts), the dark theme and GAP colours of
                                   the classic Notebook and the offline slide assets;
* Makefile                         adds the targets `slides` and `slides-init`;
* .gitignore                       ignores slides/ and .jupyter/;
* scripts/serve_jupyter.sh         drops an earlier local workaround (the image has it now);
* the leftovers of earlier versions (old wheel, .jupyter/, a .patch file) are removed.

Every edit looks for a fixed anchor in the file; when an anchor is not found the file is left
untouched and a WARNING says which one, so nothing is ever half-edited.
"""

from __future__ import annotations

import shutil
import sys
from pathlib import Path

ROOT = Path.cwd()

WHEEL = "jupyterlab_gap_highlight-0.2.0-py3-none-any.whl"
OLD_WHEELS = ["jupyterlab_gap_highlight-0.1.0-py3-none-any.whl"]
REQUIREMENT = "jupyterlab_rise==0.43.1"
LOCK_LINES = ["jupyterlab-mathjax3==4.3.0", "jupyterlab_rise==0.43.1"]
DROPPED = ["jupyterlab-deck", "jupyterlab_fonts"]  # packages of the earlier version

DOCKERFILE_MARK = "# Look of JupyterLab"  # also matches the headings of the earlier versions
DOCKERFILE_END = "    rm -rf /tmp/lab-look"
DOCKERFILE_ANCHOR = ("pip install --no-cache-dir -r /tmp/requirements/requirements.txt "
                     "-c /tmp/requirements/requirements.lock")
DOCKERFILE_BLOCK = f"""\
# ---------------------------------------------------------------------------
# Look of JupyterLab, of the classic Notebook and of presentations (the same for every clone):
#   * JupyterLab: the GAP highlighter and the slide badges of the cells (a prebuilt wheel; the
#     source is in jupyter-extras/) and the defaults in jupyterlab-overrides.json: dark theme,
#     RISE (live slideshow, Alt+R) in a dark reveal.js theme and the slide-type shortcuts;
#   * the classic Notebook has no themes: notebook-custom.css (dark, Visual Studio Code Dark+)
#     and notebook-custom.js (the menu Theme, dark or white, and GAP highlighting) are installed
#     as its custom.css and custom.js, and notebook-rise.json sets the defaults of its RISE;
#   * the offline copies of reveal.js, MathJax and jQuery used by `make slides`.
# RISE itself comes from requirements.txt. The wheel is a local file, so it is installed apart
# from it (requirements.txt holds pinned releases only). The last commands fail the build
# when an extension or one of the files is missing.
# ---------------------------------------------------------------------------
COPY --chown=${{NB_USER}} scripts/docker/{WHEEL} \\
     scripts/docker/jupyterlab-overrides.json scripts/docker/slides-assets.tar.gz \\
     scripts/docker/notebook-custom.css scripts/docker/notebook-custom.js \\
     scripts/docker/notebook-rise.json /tmp/lab-look/
RUN pip install --no-cache-dir --no-deps /tmp/lab-look/{WHEEL} && \\
    mkdir -p ${{VIRTUAL_ENV}}/share/jupyter/lab/settings ${{VIRTUAL_ENV}}/share/diagonal/slides-assets \\
             ${{VIRTUAL_ENV}}/etc/jupyter/nbconfig && \\
    cp /tmp/lab-look/jupyterlab-overrides.json ${{VIRTUAL_ENV}}/share/jupyter/lab/settings/overrides.json && \\
    cp /tmp/lab-look/notebook-rise.json ${{VIRTUAL_ENV}}/etc/jupyter/nbconfig/rise.json && \\
    tar -xzf /tmp/lab-look/slides-assets.tar.gz -C ${{VIRTUAL_ENV}}/share/diagonal/slides-assets && \\
    custom="$(python3 -c 'import os, nbclassic; print(os.path.join(os.path.dirname(nbclassic.__file__), "static", "custom"))')" && \\
    cp /tmp/lab-look/notebook-custom.css "${{custom}}/custom.css" && \\
    cp /tmp/lab-look/notebook-custom.js "${{custom}}/custom.js" && \\
    grep -q cm-gap-control "${{custom}}/custom.css" && grep -q 'defineMode(.gap.' "${{custom}}/custom.js" && \\
    jupyter labextension list > /tmp/lab-look/list.txt 2>&1 && \\
    cat /tmp/lab-look/list.txt && \\
    grep -q jupyterlab-gap-highlight /tmp/lab-look/list.txt && \\
    grep -q jupyterlab-rise /tmp/lab-look/list.txt && \\
    jupyter server extension list 2>&1 | grep -q jupyterlab_rise && \\
    rm -rf /tmp/lab-look"""

MAKEFILE_MARK = "# Presentations (reveal.js slides made from a notebook)"
MAKEFILE_BLOCK = """\
# ---------------------------------------------------------------------------------------
# Presentations (reveal.js slides made from a notebook)
# ---------------------------------------------------------------------------------------

# SKIP: sections to hide, for example SKIP=5,6 (the headings that start with "5." and "6.").
SKIP ?=
SLIDES_NB := $(if $(NB),$(if $(wildcard $(NB)),$(NB),notebook/$(basename $(notdir $(NB))).ipynb),$(if $(filter 1,$(words $(NOTEBOOKS))),$(NOTEBOOKS),))

slides-init: | $(IMAGE_DEP) ## Slide types are proposed and written into a notebook (NB=name, SKIP=5,6); then edit them in JupyterLab
\t@test -n "$(SLIDES_NB)" || { echo "there are several notebooks: say which one, for example: make slides-init NB=name"; exit 1; }
\t@test -f "$(SLIDES_NB)" || { echo "notebook not found: $(SLIDES_NB)"; exit 1; }
\t@$(RUN) python3 scripts/nbslides.py "$(SLIDES_NB)" --init $(if $(SKIP),--skip-sections $(SKIP))

slides: | $(IMAGE_DEP) ## A static presentation (a web page to hand out) is made from a notebook (NB=name, SKIP=5,6)
\t@test -n "$(SLIDES_NB)" || { echo "there are several notebooks: say which one, for example: make slides NB=name"; exit 1; }
\t@test -f "$(SLIDES_NB)" || { echo "notebook not found: $(SLIDES_NB)"; exit 1; }
\t@$(RUN) python3 scripts/nbslides.py "$(SLIDES_NB)" --html $(if $(SKIP),--skip-sections $(SKIP))
\t@echo "Open it with:  xdg-open slides/$(basename $(notdir $(SLIDES_NB)))_deck.slides.html"
"""

GITIGNORE_MARK = "# Presentations made with `make slides`"
GITIGNORE_BLOCK = """
# Presentations made with `make slides` (decks, slide lists and the offline copy of reveal.js)
# are generated; /.jupyter/ was a local workaround that the Docker image replaces.
/slides/
/.jupyter/
"""

OLD_SERVE_LINE = ("-e JUPYTER_PATH=/work/.jupyter/data "
                  "-e JUPYTERLAB_SETTINGS_DIR=/work/.jupyter/settings")


def say(name: str, status: str) -> None:
    print(f"  {name:<34} {status}")


def read(path: str):
    file = ROOT / path
    return file.read_text(encoding="utf-8") if file.is_file() else None


def write(path: str, text: str) -> None:
    (ROOT / path).write_text(text, encoding="utf-8")


def package_name(line: str) -> str:
    """The normalised name of a requirement or lock line ('Jupyter_Lab>=4' -> 'jupyter-lab')."""
    for separator in ("==", ">=", "<=", "<", ">", "~=", "!="):
        line = line.split(separator)[0]
    return line.strip().lower().replace("_", "-")


def is_entry(line: str) -> bool:
    return bool(line.strip()) and not line.lstrip().startswith("#")


def drop_packages(lines: list, names: list) -> list:
    """Remove the entries of ``names``, and the comment line directly above a removed entry."""
    wanted = {package_name(n) for n in names}
    kept: list = []
    for line in lines:
        if is_entry(line) and package_name(line) in wanted:
            if kept and kept[-1].lstrip().startswith("#") and "Presentation mode" in kept[-1]:
                kept.pop()
            continue
        kept.append(line)
    return kept


def edit_requirements() -> None:
    path = "scripts/docker/requirements.txt"
    text = read(path)
    if text is None:
        return say(path, "WARNING: file not found")
    lines = text.splitlines()
    new = drop_packages(lines, DROPPED)
    dropped = len(new) < len(lines)
    if not any(is_entry(ln) and package_name(ln) == package_name(REQUIREMENT) for ln in new):
        block = ["# RISE: the live slideshow of the notebooks in JupyterLab (Alt+R).", REQUIREMENT]
        for index, line in enumerate(new):
            if line.strip().lower().startswith("jupyterlab>="):
                new[index + 1:index + 1] = block
                break
        else:
            new += [""] + block
    if new == lines:
        return say(path, "already done")
    write(path, "\n".join(new) + "\n")
    say(path, "RISE added" + (", jupyterlab-deck dropped" if dropped else ""))


def edit_lock() -> None:
    path = "scripts/docker/requirements.lock"
    text = read(path)
    if text is None:
        return say(path, "WARNING: file not found")
    lines = text.splitlines()
    new = drop_packages(lines, DROPPED)
    for entry in LOCK_LINES:
        if any(is_entry(ln) and package_name(ln) == package_name(entry) for ln in new):
            continue
        position = len(new)
        for index, line in enumerate(new):
            # `pip freeze` orders the lines by package name
            if is_entry(line) and line.split("==")[0].lower() > entry.split("==")[0].lower():
                position = index
                break
        new.insert(position, entry)
    if new == lines:
        return say(path, "already done")
    write(path, "\n".join(new) + "\n")
    say(path, "RISE pins added, the pins of Deck dropped")


def edit_dockerfile() -> None:
    path = "Dockerfile"
    text = read(path)
    if text is None:
        return say(path, "WARNING: file not found")
    lines = text.splitlines()
    block = DOCKERFILE_BLOCK.splitlines()
    mark = next((i for i, ln in enumerate(lines) if ln.startswith(DOCKERFILE_MARK)), None)
    if mark is not None:  # an earlier version of the block: replace it
        start = mark - 1 if mark > 0 and lines[mark - 1].startswith("# ---") else mark
        end = next((i for i in range(mark, len(lines)) if lines[i].rstrip() == DOCKERFILE_END), None)
        if end is None:
            return say(path, "WARNING: the end of the earlier layer was not found")
        if lines[start:end + 1] == block:
            return say(path, "already done")
        lines[start:end + 1] = block
        write(path, "\n".join(lines) + "\n")
        return say(path, "the layer was updated")
    for index, line in enumerate(lines):
        if DOCKERFILE_ANCHOR in line:
            if line.rstrip().endswith("\\"):
                return say(path, "WARNING: unexpected layout around the pip install line")
            lines[index + 1:index + 1] = [""] + block
            write(path, "\n".join(lines) + "\n")
            return say(path, "added the layer with the extension, the defaults and the assets")
    say(path, "WARNING: the `pip install -r requirements.txt` line was not found")


def edit_makefile() -> None:
    path = "Makefile"
    text = read(path)
    if text is None:
        return say(path, "WARNING: file not found")
    lines = text.splitlines()
    block = MAKEFILE_BLOCK.splitlines() + [""]
    phony = next((i for i, ln in enumerate(lines) if ln.startswith(".PHONY:")), None)
    git = next((i for i, ln in enumerate(lines) if ln.strip() == "# Git hooks"), None)
    if phony is None or git is None or git < 1 or not lines[git - 1].startswith("# ---"):
        return say(path, "WARNING: the `# Git hooks` section or the .PHONY line was not found")
    mark = next((i for i, ln in enumerate(lines) if ln.strip() == MAKEFILE_MARK), None)
    if mark is not None:  # an earlier version of the block: replace it
        start = mark - 1 if lines[mark - 1].startswith("# ---") else mark
        end = git - 1  # the dashes above `# Git hooks`
        if lines[start:end] == block:
            changed = False
        else:
            lines[start:end] = block
            changed = True
    else:
        lines[git - 1:git - 1] = block
        changed = True
    phony = next(i for i, ln in enumerate(lines) if ln.startswith(".PHONY:"))
    words = [w for w in lines[phony].split()[1:] if w not in ("slides", "slides-init")]
    wanted = ".PHONY: slides slides-init " + " ".join(words)
    if lines[phony] != wanted:
        lines[phony] = wanted
        changed = True
    if not changed:
        return say(path, "already done")
    write(path, "\n".join(lines) + "\n")
    say(path, "the targets `slides` and `slides-init` are in place")


def edit_gitignore() -> None:
    path = ".gitignore"
    text = read(path)
    if text is None:
        return say(path, "WARNING: file not found")
    if GITIGNORE_MARK in text:
        return say(path, "already done")
    write(path, text.rstrip("\n") + "\n" + GITIGNORE_BLOCK)
    say(path, "ignores slides/ and .jupyter/")


def edit_serve_script() -> None:
    path = "scripts/serve_jupyter.sh"
    text = read(path)
    if text is None:
        return say(path, "WARNING: file not found")
    lines = text.splitlines()
    kept = [ln for ln in lines if ln.strip() != OLD_SERVE_LINE]
    if len(kept) == len(lines):
        return say(path, "already clean")
    write(path, "\n".join(kept) + "\n")
    say(path, "removed the local workaround line")


def remove_leftovers() -> None:
    for name in OLD_WHEELS:
        old = ROOT / "scripts" / "docker" / name
        if old.is_file():
            old.unlink()
            say("scripts/docker/" + name[:20] + "...", "removed (an older version)")
    patch = ROOT / "jupyter-extras" / "serve_jupyter_extras.patch"
    if patch.is_file():
        patch.unlink()
        say("jupyter-extras/*.patch", "removed (no longer needed)")
    local = ROOT / ".jupyter"
    if not local.is_dir():
        return
    allowed = {"data", "settings"}
    if {p.name for p in local.iterdir()} <= allowed:
        shutil.rmtree(local)
        say(".jupyter/", "removed (the image has the extensions now)")
    else:
        say(".jupyter/", "WARNING: it holds other files; remove it by hand if you do not need it")


def main() -> int:
    needed = ["Dockerfile", "Makefile", f"scripts/docker/{WHEEL}",
              "scripts/docker/slides-assets.tar.gz", "scripts/docker/jupyterlab-overrides.json",
              "scripts/docker/notebook-custom.css", "scripts/docker/notebook-custom.js",
              "scripts/docker/notebook-rise.json"]
    missing = [name for name in needed if not (ROOT / name).is_file()]
    if missing:
        print("error: run this from the root of the repository, after unzipping the package;")
        print("       missing:", ", ".join(missing))
        return 2
    print("Editing the repository in", ROOT)
    edit_requirements()
    edit_lock()
    edit_dockerfile()
    edit_makefile()
    edit_gitignore()
    edit_serve_script()
    remove_leftovers()
    print("Done. Next: make image && make test-scripts && make jupyter")
    return 0


if __name__ == "__main__":
    sys.exit(main())
