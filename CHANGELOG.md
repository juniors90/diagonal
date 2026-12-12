# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Every release must also be
reflected in `CITATION.cff` (`version` and `date-released`); `make release-check` verifies it.

## [Unreleased]

## [1.0.0] - 2026-12-10

### Added

- Notebook `notebook/nichols_dim_8_documented.ipynb`: the Nichols algebra of dimension 8 of type
  A2 (braiding parameter `q12` indeterminate) is computed in GAP with GBNP: Groebner basis, PBW
  basis, change-of-basis matrix, matrices of `x1`, `x2` and `y1`, `y2` on the Verma module, and the
  scalar `c(beta)` of `y_top x_top`. The notebook contains 47 checks.
- Notebook `notebook/nichols_dim_8_documented_sqg.ipynb`: the same computation in layers; the
  functions that do not depend on GBNP carry the prefix `SQG_`, so that they can be packaged later
  without adding GBNP as a dependency.
- Declarative pipeline from notebooks to GAP scripts: `make gap` generates `gap/*.g` and the tests
  verify that the committed files are up to date; `make execute` refreshes the stored outputs.
- Docker image with GAP 4.16.1 and GBNP 1.2.0 (versions pinned in `versions.env`), a locked Python
  environment and the Jupyter kernel `gapcito`, started by a supervised launcher.
- JupyterLab in the background (`make jupyter`, `make url`, `make stop`, `make logs`) and the
  classic Jupyter Notebook as a secondary interface (`make notebook`).
- PDF export of the notebooks from Jupyter ("PDF via LaTeX") and with `jupyter nbconvert --to pdf`:
  the image contains `pandoc` and XeLaTeX, and the build checks the export.
- Git hooks (`make hooks`): `pre-commit` regenerates the `.g` file of every notebook and adds it to
  the commit, and `pre-push` runs the checks of CI on the commit that is pushed.
- Background runs of a notebook with a live log (`make bg`, `make follow`, `make jobs`,
  `make cancel`).
- Test suite (`make test`) and complete validation (`make check`), both also run by the GitHub
  Actions workflow.
- `make todo` and `make release-check` to find what is still to be completed before a release.
- `LICENSE` (GPL-3.0) and `CITATION.cff`.
