#!/usr/bin/env bash
# Verify that a notebook can be exported to PDF through LaTeX (in Jupyter: "Download as" ->
# "PDF via LaTeX"): a small notebook is converted with nbconvert, which needs pandoc and XeLaTeX.
# The script is run while the Docker image is built, and it can be run by hand inside the container.
set -euo pipefail

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
cd "${work}"

python3 - <<'PY'
import nbformat

nb = nbformat.v4.new_notebook()
nb.cells = [
    nbformat.v4.new_markdown_cell("# Export check\n\nA formula: $q_{12}^{-1}$, and an accent: Gröbner."),
    nbformat.v4.new_code_cell("Print(1);"),
]
nbformat.write(nb, "check.ipynb")
PY

if ! jupyter nbconvert --to pdf check.ipynb >nbconvert.log 2>&1; then
    cat nbconvert.log >&2
    echo "the PDF export of notebooks is broken (pandoc and XeLaTeX are required)" >&2
    exit 1
fi
test -s check.pdf
echo "PDF export of notebooks works ($(pandoc --version | head -1), $(xelatex --version | head -1))"