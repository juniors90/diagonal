# Nichols algebras of diagonal type — thesis workspace

[![CI](https://github.com/juniors90/diagonal/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/juniors90/diagonal/actions/workflows/ci.yml)
[![LieGroup | FAMAF](https://img.shields.io/badge/LieGroup-FAMAF-ffda00)](https://teoriadelie.famaf.unc.edu.ar/)
![GAP](https://img.shields.io/badge/GAP-4.16.1-blue)
![GBNP](https://img.shields.io/badge/GBNP-1.2.0-blue)
![Docker](https://img.shields.io/badge/Environment-Docker-2496ED?logo=docker&logoColor=white)
![Jupyter](https://img.shields.io/badge/Notebooks-Jupyter-F37626?logo=jupyter&logoColor=white)
![LaTeX](https://img.shields.io/badge/Documents-LaTeX-008080)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPL--3.0--or--later-blue.svg)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/juniors90/diagonal)](https://github.com/juniors90/diagonal/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/juniors90/diagonal)](https://github.com/juniors90/diagonal/forks)
[![GitHub watchers](https://img.shields.io/github/watchers/juniors90/diagonal)](https://github.com/juniors90/diagonal/watchers)
[![GitHub issues](https://img.shields.io/github/issues/juniors90/diagonal)](https://github.com/juniors90/diagonal/issues)
[![Last commit](https://img.shields.io/github/last-commit/juniors90/diagonal)](https://github.com/juniors90/diagonal/commits/main)
[![Commit activity](https://img.shields.io/github/commit-activity/m/juniors90/diagonal)](https://github.com/juniors90/diagonal/graphs/commit-activity)
[![Latest release](https://img.shields.io/github/v/release/juniors90/diagonal?display_name=tag)](https://github.com/juniors90/diagonal/releases/latest)
[![GitHub tag](https://img.shields.io/github/v/tag/juniors90/diagonal?sort=semver)](https://github.com/juniors90/diagonal/tags)

This repository contains the computations of a thesis on Hopf algebras and Nichols algebras of
diagonal type. They are carried out in [GAP](https://www.gap-system.org/) with the package
[GBNP](https://github.com/gap-packages/gbnp) (non-commutative Gröbner bases), in Jupyter notebooks
that document every step. The private TeX notes of the author are not part of the repository (see
[Local TeX notes](#local-tex-notes)).

The whole project is built, tested and reproduced through a single Docker image and a single
`Makefile`. The same commands are executed on every workstation and in continuous integration,
so that the results do not depend on the versions of the tools installed on a particular machine.

## Contents

| Path | Purpose |
| --- | --- |
| `notebook/` | GAP Jupyter notebooks. They are the sources of all computations. |
| `gap/` | Plain `.g` files that are generated from the notebooks (never edited by hand). |
| `tex/` | **Local and optional**: private LaTeX notes. The directory is ignored by Git, so a clone does not have it (see [Local TeX notes](#local-tex-notes)). |
| `scripts/` | Python scripts (standard library only) and the shell launcher of the background runs that are called by the Makefile. |
| `scripts/git-hooks/` | The git hooks (`pre-commit`, `pre-push`) that are installed with `make hooks` (see [Git hooks](#git-hooks)). |
| `scripts/docker/` | The installation scripts, the dependency lists and the kernel launcher of the Docker image (`apt-packages.txt`, `requirements.txt`, `requirements.lock`, `gapkernel.py`, `check_pdf_export.sh`). |
| `tests/` | Unit tests of the scripts, of the kernel launcher, of the background runs and of the git hooks. |
| `versions.env` | The pinned versions and checksums of GAP and GBNP. |
| `Dockerfile` | The definition of the image in which everything is run. |
| `Makefile` | The single entry point of the project. |
| `.github/workflows/ci.yml` | The continuous integration workflow. |
| `LICENSE` | The GNU General Public License, version 3. |
| `CITATION.cff` | The citation metadata of the project (its `version` and `date-released` are updated at every release). |
| `CHANGELOG.md` | The history of the releases, with a section `[Unreleased]` for the changes that are not released yet. |
| `build/` | Generated files (PDFs, LaTeX auxiliary files, logs, background runs). It is ignored by Git. |

Notebooks currently kept in `notebook/`:

- `nichols_dim_8_documented.ipynb` computes the regular representation of a rank-2 Nichols
  algebra of dimension 8 over the field of rational functions in an indeterminate `q_12`, and the
  action of `y_top x_top` on a Verma module. The derivations are explained in the markdown cells.
- `nichols_dim_8_documented_sqg.ipynb` is the same computation, organised in layers: the
  functions that do not need GBNP carry the prefix `SQG_` and are the candidates for a future
  package, whereas the functions that call GBNP are kept without the prefix (see
  [Dependencies on GBNP](#dependencies-on-gbnp)).
- `nichols_dim_64_documented_sqg.ipynb` is the rank-3 counterpart: the Nichols algebra of type A3
  at q = -1 (dimension 64) with generic parameters `q12`, `q23` and `q13`. The functions are written for
  any number of generators, the notebook proves with skew derivations that the eight relations define
  the Nichols algebra, computes the regular representation and the Verma module, finds the closed form of
  `c(beta)` (one factor per positive root) and the simple quotients, and recomputes the rank-2 algebra
  with the same functions.
- `nichols_dim_1024_documented_sqg.ipynb` is the rank-4 counterpart: the Nichols algebra of type A4
  at q = -1 (dimension 1024) with the parameters `q12`, `q23` and `q34` (the entries between vertices that
  are not joined are fixed to 1; a numerical check with them different from 1 is included). Because of
  the size, the change of basis is handled by blocks of the Z^4-grading and the matrices are sparse. The
  fifteen defining relations are found by a search by multidegree and proved, with skew derivations, to
  define the Nichols algebra; the notebook computes the regular representation, the Verma module, the
  closed form of `c(beta)` (ten factors, one per positive root) and the simple quotients on a grid of 256
  weights, and recomputes the rank-3 algebra with the same functions. A run takes about 4 minutes.
- `nichols_dim_144_documented_sqg.ipynb` applies the same functions to a Nichols algebra that is not of
  Cartan type: the algebra of unidentified type ufo(7) (rank 2, dimension 144, braiding over
  Q(zeta_12)), studied by Andruskiewitsch, Angiono, Mejia and Renz in
  [arXiv:1608.06395](https://arxiv.org/abs/1608.06395). The free parameter `q12` takes numerical values. The three
  defining relations are found by a search by multidegree and proved, with skew derivations, to define the Nichols
  algebra. The notebook proves that `c(beta)` is, as a polynomial in the weight, a constant times the Shapovalov
  determinant printed in that paper, and compares the simple quotients with the paper: the 47 families of its Table 1
  (dimension, maximal degree and the family of the twisted module) and the 144 weights of its Example 3.39. The counts
  of its Table 6 are not reproduced, for a reason that is explained in the notebook (the expanded lists of some
  families in the paper disagree with its own defining conditions). A run takes about 20 seconds.
- `nichols_dim_144_documented_sqg_symbolic.ipynb` is the same computation with `q12` an **indeterminate**: all
  the arithmetic is done over the field of rational functions Q(zeta_12)(q12). It shows that the dependence of
  `c(beta)` on `q12` is exactly the monomial `q12^-26`, specializes the symbolic matrices at eight numerical
  values of `q12` and compares them with an independent numerical computation, and repeats the comparison with the
  paper. Because GAP has no `RankMat` or `NullspaceMat` for matrices over rational functions, the notebook defines
  its own Gaussian elimination. A run takes about 35 seconds.

## Requirements

Only **Docker** and **GNU Make** are required on the host. GAP, GBNP, the GAP Jupyter kernel,
JupyterLab, Jupyter Notebook, TeX Live and Python are provided by the image, which is built automatically the
first time it is needed (about 5 GB of
disk space, most of it TeX Live with its fonts and the full GAP distribution; the first build
takes several minutes and downloads about 3 GB). Later runs reuse the image.

## Quick start

```
make help      # the list of targets is shown
make hooks     # once per clone: the .g files follow the notebooks at every commit, and every push is checked
make test      # unit tests, generated .g files and notebooks are verified
make pdf       # the local notes tex/*.tex, if there are any, are compiled to build/pdf/*.pdf
make check     # test + pdf: the complete validation, as it is run in CI
make shell     # an interactive shell is opened in the image, with the project mounted at /work
make jupyter   # JupyterLab is started in the background (the link with the token is printed)
make url       # the link of the running Jupyter server is printed again, from any terminal
make stop      # the Jupyter server is stopped
make notebook  # the classic Jupyter Notebook is started instead (secondary interface)
make bg NB=nichols_dim_8_documented_sqg   # a notebook is run in GAP in the background, with a log
make follow    # the log of that run is followed live (Ctrl-C only detaches)
make jobs      # the background runs are listed
make cancel    # the background run is stopped
```

## Targets

| Target | Effect |
| --- | --- |
| `help` | The targets are listed (default). |
| `image` | The Docker image is built if it does not exist. Every other target calls it implicitly. |
| `rebuild-image` | The image is rebuilt from scratch; the base image and the apt packages are refreshed. |
| `info` | The versions of GAP, GBNP, LaTeX and Python are reported. |
| `shell` | An interactive shell is opened in the image. |
| `jupyter` | JupyterLab (the default interface) is started in the background on `localhost`, on the first free port from `JUPYTER_PORT` (default 8888), with the project as its root. The link with the token is printed. |
| `notebook` | The classic Jupyter Notebook is started in the same way (secondary interface). |
| `url` | The link (with the token) of the running Jupyter server of the project is printed. |
| `logs` | The log of the running Jupyter server is shown. |
| `stop` | The running Jupyter server of the project is stopped. |
| `bg` | The notebook `NB` (or its `.g` file) is run in GAP **in the background**; the log is written to `build/jobs/NAME.log`. The command returns at once (see [Background runs](#background-runs)). |
| `follow` | The log of a background run is shown live, and a summary is printed when the run ends. Ctrl-C only detaches; the run keeps going. |
| `jobs` | The background runs are listed with their state, time and result. |
| `cancel` | A background run is stopped (GAP and every process that it started). |
| `gap` | `gap/*.g` is generated from `notebook/*.ipynb`. |
| `check-gap` | It is verified that the committed `gap/*.g` files agree with the notebooks. |
| `execute` | Every notebook is executed in GAP and the outputs stored in it are refreshed. |
| `check-outputs` | It is verified that the stored outputs agree with a fresh execution. |
| `test-scripts` | The unit tests of the scripts and of the kernel launcher are run (inside the image, this includes kernel restarts with the real GAP kernel). |
| `test-notebooks` | Every notebook is run in GAP; errors and missing checks are reported. |
| `test-kernel` | Every notebook is executed with the Jupyter kernel `gapcito`, exactly as in the browser. |
| `test` | `test-scripts`, `check-gap`, `test-notebooks`, `check-outputs` and `test-kernel`. |
| `pdf` | Every `tex/*.tex` that is present is compiled with `latexmk`; the logs are inspected afterwards. Without `tex/` nothing is done, and it is not an error. |
| `check` | `test` and `pdf`. |
| `all` | `gap` and `pdf`. |
| `check-versions` | It is reported whether newer releases of GAP or GBNP exist. |
| `update-versions` | `versions.env` is updated to the latest releases. |
| `lock` | `scripts/docker/requirements.lock` is regenerated from `requirements.txt`. |
| `hooks` | The git hooks of the project are installed (`git config core.hooksPath scripts/git-hooks`): see [Git hooks](#git-hooks). |
| `unhooks` | The git hooks are uninstalled. |
| `todo` | The placeholders (`YOUR-…`, `USER/REPOSITORY`, `CHANGEME`) and the to-do markers (`TODO`, `FIXME`, `XXX`) that are still in the repository are listed. <!-- release-check: ignore --> |
| `release-check` | It is verified that a release is ready: no placeholders, and `CITATION.cff` and `CHANGELOG.md` agree on the version and the date (see [Releases](#releases)). |
| `clean` | The `build/` directory is removed, including the logs of the background runs. |
| `distclean` | `build/` and the Docker images of the project are removed. |

Six variables can be overridden on the command line:

- `USE_DOCKER=0` — the commands are run on the host instead of in the image (see below);
- `MIN_CHECKS=N` — the minimum number of verification lines expected from each notebook
  (default: 1);
- `JUPYTER_PORT=N` — the first host port that `make jupyter` and `make notebook` try (default: 8888);
- `FOREGROUND=1` — `make jupyter` and `make notebook` keep the server in the terminal instead of
  starting it in the background (default: 0);
- `NB=name` — the notebook of `make bg`, `make follow` and `make cancel`. It is the name of the
  notebook with or without its path and extension (`name`, `name.ipynb`, `notebook/name.ipynb`,
  `gap/name.g`). It can be omitted when the project has a single notebook, or a single background
  run;
- `JOB_TIMEOUT=S` — the time limit of a background run, in seconds (default: 0, no limit).

## The Docker image

The image is defined by the `Dockerfile`, which is organised in commented sections:

- **Base and user.** The base is `ubuntu:24.04`. It was chosen because GAP, the Jupyter stack and
  TeX Live were verified to build and run on it; the previous LTS (20.04) has reached the end of
  its standard support and ships Python 3.8. A non-root user `juniors90` with uid 1000 and
  `HOME=/home/juniors90` is created (the layout that Binder expects). The default user `ubuntu` of the base
  image, which also has uid 1000, is removed first.
- **System packages.** They are listed in `scripts/docker/apt-packages.txt`.
- **GAP.** It is compiled from the official release tarball by `scripts/docker/install_gap.sh`
  into `/opt/gap`. The bundled GBNP is replaced by the pinned release, and the packages with C
  code that the Jupyter kernel needs (`io`, `crypting`, `zeromqinterface`, `json`) are built.
- **Python virtual environment.** JupyterLab 4, Jupyter Notebook 6, RISE, `jupyter_francy` and
  the other packages are installed in `/opt/venv` (Ubuntu 24.04 does not allow system-wide `pip` installs).
  The direct requirements and pins are in `scripts/docker/requirements.txt`, and the exact
  versions of all packages are frozen in `scripts/docker/requirements.lock`.
- **Kernel and extensions.** The GAP kernel is registered as `gapcito`, which is the kernel name
  stored in the notebooks, by `scripts/docker/install_kernel.sh`. The kernel is started through the
  supervised launcher `scripts/docker/gapkernel.py` (see below). The kernel and the notebook
  extensions are installed in the virtual environment (`--sys-prefix`), so that they work under any uid.
- **PDF export of notebooks.** `pandoc`, XeLaTeX (`texlive-xetex`) and `texlive-plain-generic`, which
  `nbconvert` needs, are installed in the last layer, so that the earlier layers (GAP included) are
  reused from the Docker build cache when the image is rebuilt. `scripts/docker/check_pdf_export.sh`
  exports a small notebook while the image is built: a missing package fails the build, not the user.

The Makefile runs the containers with the uid and gid of the invoking user and mounts the project
at `/work`, so that the files that are written (PDFs, generated `.g` files, notebook outputs) are
owned by the user and not by root. The repository itself is never copied into the image.

## Declarative project layout

The Makefile contains no list of files. Notebooks and (when present) TeX sources are discovered with
wildcards, and every file is processed by a pattern rule:

- a notebook that is saved as `notebook/name.ipynb` is converted to `gap/name.g`, run in GAP,
  and checked by `make gap`, `make test` and `make execute`;
- a local note that is saved as `tex/name.tex` is compiled to `build/pdf/name.pdf` by `make pdf`.

New material is therefore added by saving the file in the right folder and running `make` again.
The Makefile and the CI workflow never have to be edited. Only the files that changed are
processed again.

## Notebooks

### Conversion to `.g`

`scripts/nb2g.py` converts a notebook into a plain GAP file. Code cells are copied verbatim, and
markdown cells are written as `##` comment blocks. The result contains no timestamps or absolute
paths, so that the same notebook always yields the same file. The conversion is run with
`make gap`. The generated files are committed, and `make check-gap` (also part of `make test`)
fails when a committed file is outdated. With the [git hooks](#git-hooks) installed, a `.g` file is
regenerated automatically at every commit, so that a notebook can be edited freely.

A single notebook can also be converted by hand:

```
make shell
python3 scripts/nb2g.py notebook/name.ipynb -o gap/name.g
```

### Verification

`scripts/gaprun.py` runs each `.g` file in a fresh GAP session. A run is accepted only when
GAP exits normally, no GAP error or syntax error is printed (GAP exits with status 0 after a
syntax error, so the output is inspected as well), and at least `MIN_CHECKS` verification lines
are printed. A verification line is a line that ends with `: true`; such lines are produced by the
`Verify` helper that is defined in the notebooks. The complete output of every run is saved in
`build/logs/`.

### Stored outputs

The outputs that are displayed when a notebook is opened are produced by `scripts/nbexec.py`.
All code cells are executed in one GAP session, the printed text is stored in the corresponding
cells, and the GAP version is recorded in the notebook metadata. The sources of the cells are
never modified, and a notebook is left untouched when any cell fails. The outputs are refreshed
with `make execute`, and `make check-outputs` verifies that they are up to date.

### Jupyter

`make jupyter` starts **JupyterLab** from the image in the background, with the kernel `gapcito`, and
prints the link to open. `make notebook` does the same with the classic **Jupyter Notebook** (the
secondary interface, which RISE and the notebook extensions need). Both are handled by
`scripts/serve_jupyter.sh`:

- The first free host port from `JUPYTER_PORT` (default 8888) is used, so that other containers on
  the machine do not interfere. The server listens on `127.0.0.1` only.
- The same port is used inside the container. Every address that Jupyter prints in its own log is
  therefore reachable from the host. (With a fixed internal port 8888, the log showed addresses with
  the wrong port whenever the host port was another one, and JupyterLab hides the token in its log.)
- The login token is generated by the script and passed to Jupyter, so that the complete link is
  known. A new token is generated at every start.
- `make url` prints the link (with the token) of the servers of the project that are running, from
  any terminal. `make logs` shows their log (it contains the `gapkernel:` lines of the kernel
  launcher), and `make stop` stops them.
- The containers are named after the image, the mode and the project directory, so that copies of the
  project in other directories never see each other's servers. A second `make jupyter` reuses the
  server that is running.
- `make jupyter FOREGROUND=1` keeps the server in the terminal instead (it is stopped with Ctrl-C);
  the link is printed first.

A notebook is exported to PDF from the interface (JupyterLab: *File → Save and Export Notebook As → PDF*;
classic Notebook: *File → Download as → PDF via LaTeX*) or from a shell (`make shell`, then
`jupyter nbconvert --to pdf notebook/NAME.ipynb`). The export shows the stored outputs; the notebook is not
executed. The images that were built before `pandoc` was added to the image fail with "Pandoc wasn't
found": the image is rebuilt automatically by the next `make` command, because its name changes.

`make test-kernel` executes every notebook headlessly with that same kernel (`jupyter nbconvert
--execute`; the executed copies are written to `build/exec/`) and inspects the outputs with
`scripts/nbcheck.py`. The inspection is necessary because the GAP kernel does not make `nbconvert`
fail when GAP reports an error: the message is only written to the standard error stream of the
cell. A notebook is rejected when an error or syntax error is found or when fewer than
`MIN_CHECKS` verification lines are printed.

Statements in the notebooks that must not echo their value end with `;;`, so that the output in
Jupyter, in the generated `.g` file and in the stored outputs is the same.

#### Restarting the kernel

A GAP kernel is a tree of two processes: the process that is started by Jupyter serves the heartbeat
and the control channels, and a forked child serves the shell, iopub and stdin channels. Jupyter
tracks only the first one, and a restarted kernel is bound to the very same ports as the old one.
When a leftover of the old child was still alive, or the child died half-way, the new kernel
failed with `Error, ZmqBind: Address already in use`: the heartbeat was still answered, but the
shell never was, so that the notebook showed endless `Nudge` and `Timeout waiting for
kernel_info_reply` messages.

For that reason the kernel is not started through the `jupyter-kernel-gap` script of the
JupyterKernel package but through `scripts/docker/gapkernel.py`, which is the process that is
tracked by Jupyter. The launcher

- frees the kernel ports when they are still held by leftovers of an earlier GAP kernel (other
  holders are only waited for, and are never killed);
- starts GAP again (three attempts) when the child dies during the start-up;
- ends the whole process tree as soon as the kernel stops, is terminated, or is half dead, so that
  no child outlives its parent; Jupyter then restarts the kernel by itself (`KernelRestarter`)
  instead of waiting for a kernel that never answers;
- reports what it does on the server log (`make logs`), with lines prefixed by `gapkernel:`.

The launcher is tested against a stand-in for GAP (`tests/test_gapkernel.py`), and, inside the
image, against the real kernel: repeated restarts, and a kernel whose ports are held by the
orphaned processes of a killed kernel.

### Background runs

A long computation does not have to occupy a terminal. `make bg NB=name` runs a notebook in GAP
**in the background** and writes everything that GAP prints to a log file, in the manner of a
`tmux` session that can be left and entered again:

```
make bg NB=nichols_dim_8_documented_sqg    # returns at once; the run goes on in a container
make follow NB=nichols_dim_8_documented_sqg  # the log is shown live; Ctrl-C only detaches
make jobs                                  # every run: state, time, result
make cancel NB=nichols_dim_8_documented_sqg  # the run is stopped
```

The argument `NB` is the name of the notebook, with or without directory and extension, or the
name of a `.g` file: `name`, `name.ipynb`, `notebook/name.ipynb`, `gap/name.g` and `name.g` are
equivalent (the notebook is preferred when both exist). It can be omitted when the project has a
single notebook (`make bg`) or a single run (`make follow`, `make cancel`). An unknown name is
reported together with the available ones.

What is written, for a notebook `name`, is in `build/jobs/` (a directory that is ignored by Git
and removed by `make clean`):

| File | Content |
| --- | --- |
| `name.log` | A header (source, GAP version, runner, start time), the output of GAP **as it is printed**, and a footer with the verdict: `==== finished: ok (GAP 4.16.1, 12.3 s, 47 checks passed) ====`, or `FAILED` followed by the problems that were found, or `stopped on request`. |
| `name.status` | The state of the run as `key=value` lines (`state`, `pid`, `started`, `checks`, `problems`, …). |
| `name.g` | The snapshot that was run: the notebook converted by `scripts/nb2g.py` (or a copy of the `.g` file). |

The verdict follows the same criteria as `make test-notebooks`: GAP must exit with status 0, no
GAP error or syntax error may be printed, and at least `MIN_CHECKS` verification lines must be
found. A run that exceeds `JOB_TIMEOUT` seconds is stopped and reported as failed.

The states that `make jobs` reports are `running`, `ok`, `failed`, `stopped` (by `make cancel`) and
`died` (the process disappeared without writing a verdict, for example because the machine was
restarted or the container was removed). A run that is already going is not started twice; when a
finished run is started again, its log is replaced.

Some details of the implementation:

- The host needs only Docker and Make. `scripts/bgjob.sh` (bash) starts a detached container of the
  image (`docker run -d --init`, with the uid and gid of the user and the project mounted at
  `/work`), and the worker `scripts/nbjob.py` (Python, standard library only) runs inside it. Both
  files are outside `scripts/docker/`, so that changing them never rebuilds the image.
- The container is named after the image, the notebook and the project directory
  (`diagonal-thesis-job-NAME-…`). It is kept after the run, so that its output can be read after a
  crash, and it is replaced by the next run of the same notebook or removed by `make cancel`.
- GAP runs in its own process group. `make cancel` ends the whole group, so that no child of GAP
  is left behind.
- With `USE_DOCKER=0` the worker is started on the host with `nohup` instead. The log and the
  status files are the same.
- Ctrl-C in `make follow` stops only the display (`== detached: the job … keeps running`). Another
  `make follow`, from any terminal, shows the log again, starting from its last lines.
- The log can also be read with any tool: `tail -f build/jobs/name.log`.

The worker, the launcher (with a stand-in for GAP and for Docker) and the cancellation of the
process tree are tested in `tests/test_nbjob.py`.

## Git hooks

The hooks are versioned in `scripts/git-hooks/`. They are installed once per clone with

```
make hooks      # git config core.hooksPath scripts/git-hooks
make unhooks    # they are uninstalled
```

- **`pre-commit`** — the `.g` file of every notebook is regenerated from the notebook that is being
  committed, and is added to the same commit. The notebook is edited as usual: `git add -A` and
  `git commit` are enough, and the committed `.g` files can never be outdated. Only Python 3 is
  needed (no Docker). The content of the index is converted, so that a notebook that is staged
  only in part (`git add -p`) is handled correctly. A notebook that cannot be converted (invalid
  JSON, or not a GAP notebook) cancels the commit.
- **`pre-push`** — the commit that is being pushed is checked as CI checks it: the committed files
  (and only them) are exported to a temporary directory, and `make test` is run there. Local
  changes that are not committed, and the local `tex/` notes, can neither hide nor cause a failure.
  The first run builds the Docker image; afterwards the check takes a few minutes. When it fails,
  the push is cancelled and the failing step is shown. Typical repairs are `make execute` (the
  outputs stored in the notebooks are refreshed) and `make gap`.

Both hooks can be skipped when it is really necessary: `git commit --no-verify`, `git push
--no-verify`, or `SKIP_PREPUSH=1 git push`. The target that the `pre-push` hook runs can be changed
with `PREPUSH_TARGET` (default: `test`).

## Dependencies on GBNP

GBNP is used for non-commutative Gröbner bases and normal forms, but a dependency on it would be
inherited by anything that is packaged later. The second notebook is therefore organised so that
the dependence stays visible and is kept to a minimum:

- Every function of the notebook that **does not** use GBNP (neither directly nor through another
  function of the notebook) carries the prefix `SQG_`, except the two small helpers `Verify` and
  `Kd`. These are the functions that can be packaged without adding a dependency.
- The functions that call GBNP (`NormalCoords`, `CoordMat`, `LeftMat`, `RightMat`, `YMat` and
  `RunPipeline`) keep their names. The GBNP functions that cause the dependency are
  `StrongNormalFormNP`, `SGrobner`, `BaseQA` and `DimQA`. The patch `MkMonicNP` is a separate
  case: it only repairs a function of GBNP, and it is not needed without GBNP.
- A line of the notebook is referred to as `Cn:k`: line `k` of the `n`-th code cell, counting only
  the code cells from the top of the notebook. Unlike the execution counter `In[n]`, this number
  does not change when the cells are run again.

The author keeps the complete registry (the pseudocode of every function and the line-by-line
sequence of the notebook) in a local note, `tex/informe_dependencias_gbnp.tex`, which is not
versioned. When that file is present, `tests/test_scripts.py` also verifies that it counts the
right number of code cells of the notebook.

## Local TeX notes

The TeX notes of the author (the study notes, the report on the dependencies on GBNP and the note
of the supervisor) are **private working documents**. The whole directory `tex/` is listed in
`.gitignore`: Git never tracks it, so nothing in it is committed or pushed, and it remains on the
disk. The notebooks, which are the documentation of the project, are what is published.

- **On the machine of the author**, `make pdf` (and therefore `make check`) compiles every
  `tex/*.tex`. The PDFs are written to `build/pdf/`, the auxiliary files to `build/tex/`, and the
  logs to `build/logs/`. After the compilation, `scripts/texlog.py` inspects the LaTeX log: a
  document is rejected when LaTeX errors or undefined references or citations are found, or when
  the cross-references have not converged. Overfull and underfull boxes and other warnings are
  only counted and reported. The documents are compiled from the repository root, so that paths
  in `\input` or `\includegraphics` are relative to the root.
- **In a clone, and in CI**, there is no `tex/` directory. `make pdf` then reports that there is
  nothing to compile, and everything else (unit tests, `.g` files, notebooks, Jupyter kernel) is
  built and tested as usual: nothing depends on the notes. A reader who wants to write notes of
  their own creates `tex/` and puts `.tex` files in it; the Makefile picks them up.

The image keeps TeX Live for the local notes (the package `mathabx`, which is needed by the note of
the supervisor, is provided only by the large Ubuntu package `texlive-fonts-extra`). All system
packages are listed in `scripts/docker/apt-packages.txt`.

If a `.tex` file was committed at some point, it must also be removed from the index with
`git rm -r --cached tex` after `tex/` is added to `.gitignore`; the history still holds it until it
is rewritten.

## Versions and reproducibility

- `versions.env` pins GAP and GBNP, each with the SHA-256 checksum of its release tarball. The
  Dockerfile receives these values as build arguments, and the installation script refuses to
  continue when a download does not match its checksum.
- GAP is compiled from the official release tarball. The copy of GBNP that is bundled with GAP is
  replaced by the pinned GBNP release.
- The Python packages are pinned by `scripts/docker/requirements.lock` (exact versions of every
  package). It is regenerated with `make lock` after `requirements.txt` is edited.
- The image is tagged with a hash of the files that define it (`Dockerfile`, `versions.env`, and
  `scripts/docker/`). A change of any of them produces a new image automatically, and an
  unchanged definition never triggers a rebuild.
- The base image (`ubuntu:24.04`) and the TeX Live packages (TeX Live 2023, as packaged by Ubuntu
  24.04) are not pinned individually. They are determined by the Ubuntu release and are refreshed
  by `make rebuild-image`.

### Updating GAP or GBNP

```
make check-versions    # it is reported whether newer releases exist
make update-versions   # versions.env is rewritten (versions and checksums)
make check             # a new image is built and the whole project is validated with it
```

The releases are queried through the GitHub API. The variable `GITHUB_TOKEN` is used when it is
set, which avoids the rate limit of unauthenticated requests.

## Running without Docker

`make test USE_DOCKER=0` runs the same commands on the host. The following tools are then
required, and their versions are not controlled by the project: GAP (4.12 or newer) with GBNP,
Python 3 with JupyterLab, Jupyter Notebook and the GAP kernel `gapcito` (for `jupyter`, `notebook` and
`test-kernel`),
`latexmk`, `pdfinfo`, the TeX packages listed in `scripts/docker/apt-packages.txt` and, for the PDF
export of notebooks, `pandoc` and XeLaTeX.
Another GAP installation can be selected with the environment variable `GAP`, and additional
options (for example package roots) can be passed with `GAP_ARGS`. The background runs
(`make bg USE_DOCKER=0`) are then processes of the host.

## Continuous integration

The workflow `.github/workflows/ci.yml` is run on every push and pull request. The Docker image
is built from the pinned versions (its layers are cached between runs), and `make check` is run
inside it, so that the unit tests, the generated `.g` files and the notebooks are verified exactly
as they are verified locally (the TeX notes are not versioned, so CI has none to compile; if
documents are ever added to `tex/`, they are compiled and their PDFs are stored as artifacts).
Once a week, `scripts/latest_versions.py --check` is run, and the job fails when a newer release
of GAP or GBNP is available.

## License and citation

The code of this repository is distributed under the terms of the GNU General Public License,
version 3 or later (see `LICENSE`). `CITATION.cff` contains the metadata that GitHub shows under
"Cite this repository": the author, the ORCID, the repository, the license, and the `version` and
`date-released` of the latest release. The affiliation is optional (the line is commented out).

## Releases

Everything that must be completed or kept in agreement is found by the project itself:

```
make todo            # the pending placeholders and to-do markers are listed, with file and line
make release-check   # fails when a placeholder remains or CITATION.cff and CHANGELOG.md disagree
```

`scripts/release.py` scans the text files of the repository. The generated `.g` files, the
notebooks, `LICENSE`, `build/` and the private `tex/` directory are not scanned.

To publish a version `X.Y.Z`:

1. In `CHANGELOG.md`, the entries of `[Unreleased]` are moved to a new section
   `## [X.Y.Z] - YYYY-MM-DD` (the sections follow [Keep a Changelog](https://keepachangelog.com/)),
   and an empty `[Unreleased]` section is left above it.
2. In `CITATION.cff`, `version` and `date-released` are set to the same values.
3. `make release-check` and `make check` are run.
4. The change is committed, and the release is tagged and pushed:
   `git tag -a vX.Y.Z -m "Version X.Y.Z" && git push origin main --tags`. A GitHub release can then
   be created from the tag.

## Conventions

- Code, comments, and documentation of this repository are written in English. The local TeX
  notes are written in Spanish.
- The Kronecker delta is always written `\delta_{i,j}` in the local LaTeX notes.
- The scripts use only the Python standard library, and each of them has a `--help` option.
