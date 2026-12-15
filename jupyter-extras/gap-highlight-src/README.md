# jupyterlab-gap-highlight

JupyterLab 4 extension for the GAP language (CodeMirror 6):

* Visual Studio Code Dark+ / Light+ colours for GAP code;
* every opener that is still unclosed (`(`, `[`, `{`, `function`, `if`, `do`, `repeat`) is red
  until it is closed, and stray closers are red too;
* a calm dark code box (no glow, high contrast);
* a badge on every cell with its place in a presentation (`2.1`, fragment, skip, notes), computed as
  RISE and reveal.js number the slides;
* the slideshow page of RISE (`Alt+R`) is made dark and larger when a dark reveal.js theme is chosen.

The wheel contains the prebuilt bundle (no Node.js is needed to install it). To rebuild it after
editing `src/`:

    npm install && npm run build            # needs Node.js 18+ and `pip install jupyter-builder`
    pip wheel . --no-deps -w dist            # needs `pip install hatchling`
    cp dist/jupyterlab_gap_highlight-*.whl ../../scripts/docker/   # from jupyter-extras/gap-highlight-src
