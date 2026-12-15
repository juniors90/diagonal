# Jupyter look and live presentations

Everything here is already inside the Docker image: a fresh clone gets it with `make image`.

## What the image contains

| What | Where it comes from |
|------|---------------------|
| Dark theme by default (Settings -> Theme still switches it) | `scripts/docker/jupyterlab-overrides.json` |
| GAP colours (Visual Studio Code Dark+/Light+), red for every opener that is still unclosed, calm dark code box | wheel `scripts/docker/jupyterlab_gap_highlight-*.whl` (source: `jupyter-extras/gap-highlight-src/`) |
| A badge on every cell with its place in a presentation (`2.1`, fragment, skip, notes) | the same wheel |
| RISE, the live slideshow of JupyterLab (`Alt+R`) | `jupyterlab_rise` in `scripts/docker/requirements.txt` |
| RISE defaults (dark `night` theme, no transition, slide numbers) and the slide-type shortcuts | `scripts/docker/jupyterlab-overrides.json` |
| Offline reveal.js, MathJax and jQuery for `make slides` | `scripts/docker/slides-assets.tar.gz` |
| The classic Notebook (`make notebook`): the menu Theme (dark / light), GAP colours, red unclosed openers | `scripts/docker/notebook-custom.css` and `notebook-custom.js` |
| The classic Notebook: RISE in the dark `night` theme | `scripts/docker/notebook-rise.json` |

The Dockerfile layer that installs them is the one headed "Look of JupyterLab and presentations".

## Presenting a notebook live (RISE)

The notebook itself becomes the presentation: code cells can be edited and run on the slides and
their output appears there (the kernel is the same as in the notebook).

1. Optional, once per notebook: `make slides-init NB=name` proposes a slide type for every cell
   (headings `#`/`##` open a slide, `###` a sub-slide, text and the code after it share a slide) and
   writes them into the notebook. Types already set by hand are kept.
2. Open the notebook in JupyterLab (`make jupyter`). Every cell shows a badge: `2.1` is column 2,
   row 1 of the presentation (the number reveal.js shows at the bottom right); `fragment`, `skip`
   and `notes` are not slides.
3. Select a cell (click on its left margin, `Esc`) and set its type:

   | Keys | Type | Meaning |
   |------|------|---------|
   | `Shift+I` | slide | new column (right arrow) |
   | `Shift+B` | sub-slide | new row in the same column (down arrow) |
   | `Shift+G` | fragment | appears on the same slide at the next key press |
   | `Shift+E` | `-` | stays on the current slide (this is what code cells usually are) |
   | `Shift+K` | skip | never shown |
   | `Shift+N` | notes | speaker notes, not shown on the slide |

   The Property Inspector (`Ctrl+Shift+U`) shows and sets the same type.
4. `Alt+R` starts the slideshow at the slide of the selected cell. Arrows move around, `W` shows all
   the slides, `F` is full screen, `?` lists the keys, `Esc` leaves. In a code cell, `Ctrl+Enter`
   runs it and stays, `Shift+Enter` runs it and moves on.

RISE only reads what is saved: after editing, save (`Ctrl+S`) and press the refresh button of the
slideshow panel, or tick "Render on Save".

## A static copy (a web page to hand out)

    make slides NB=name            # or: make slides (when there is only one notebook)
    make slides NB=name SKIP=5,6   # hide the sections whose heading starts with "5." and "6."
    xdg-open slides/name_deck.slides.html

`make slides` also prints the list of slides (`column.row`) and writes it to
`slides/name_outline.txt`. The notebook is not modified; everything goes to `slides/` (ignored by
git). This page does not run code.

## The classic Notebook (`make notebook`)

It has no theme setting of its own (only JupyterLab has one), so the image adds one: the menu
**Theme** at the right of Help (a **Theme** button next to Quit on the file list) switches between
*Dark (Visual Studio Code)*, the default, and *Light (classic)*. The browser remembers the choice
(it is kept per address, so it holds for every notebook at 127.0.0.1:8889). A slideshow is always
dark. In both themes GAP cells are coloured and the unclosed openers are red.

The classic Notebook has no font-size setting either, so the menu **Font** (next to Theme) adds
one, as JupyterLab has: **Code** (cells, outputs, prompts) and **Text** (markdown and HTML
outputs) each have *Larger*, *Smaller* (one pixel at a time, from 8 to 40 px) and *Default
(14 px)*; the menu stays open so that it can be clicked several times. The browser remembers
the sizes (keys `diagonal.notebook.codeSize` and `diagonal.notebook.textSize`) and, until one is
changed, the stock sizes are untouched. A slideshow keeps its own sizes. `Ctrl` + `+` / `-` of the
browser zooms the whole page instead.

For slides it is the easiest route: View -> Cell Toolbar -> Slideshow puts a "Slide Type" menu on
every cell (Slide, Sub-slide, Fragment, Skip, Notes, `-`), the shortcuts `Shift+I`, `Shift+B` and
`Shift+G` work in command mode (`Esc`), and `Alt+R` (or the toolbar button) starts RISE, dark, with
the same numbering. It reads the same `slideshow` metadata as JupyterLab, so a notebook can be
marked in one interface and presented from the other.

To change a colour, edit the variables at the top of the dark part of
`scripts/docker/notebook-custom.css` (the block `html:not(.nb-light) { --nb-bg: ... }`) and run
`make image`. Every rule of the dark part must start with `html:not(.nb-light)`, which is what the
menu switches off (`tests/test_lab_image.py` checks it). Do not give `#header` a border or a
margin: the page sizes the area of the notebook from the height of the header without them, and
one pixel more makes the page taller than the window, so a second scroll bar covers the real one
(the test checks that too). To remove the menu and keep only the
white theme, delete the two `cp ... custom.css/custom.js` lines of the layer in the Dockerfile.

## Rebuilding the wheel (only after editing the TypeScript source)

    cd jupyter-extras/gap-highlight-src
    npm install && npm run build         # Node.js 18+ and `pip install jupyter-builder`
    pip wheel . --no-deps -w dist        # `pip install hatchling`
    cp dist/*.whl ../../scripts/docker/  # and update the file name in the Dockerfile and in tests/test_lab_image.py
    npm test                             # unit tests (unclosed brackets, slide numbers, the GAP mode of the classic Notebook)

## Files

`apply.py` is the one-time script that edited the Dockerfile, requirements, Makefile and
.gitignore when this was added; it can be deleted.
