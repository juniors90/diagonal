# ---------------------------------------------------------------------------------------
# Build system of the thesis project.
#
# Everything is run inside a Docker image in which the pinned versions of GAP, GBNP and
# TeX Live are installed (see versions.env and Dockerfile), so that identical results are
# obtained on every machine. Only Docker and GNU Make are required on the host.
#
# The project is declarative: notebooks (notebook/*.ipynb) and TeX sources (tex/*.tex) are
# discovered automatically. When a file is added to one of those folders, `make` picks it
# up; the Makefile never has to be edited. The directory tex/ is optional and is not
# versioned (.gitignore): a clone without it builds and tests everything else.
#
# Run `make help` for the list of targets.
# ---------------------------------------------------------------------------------------

SHELL := /bin/bash
.DEFAULT_GOAL := help

# Pinned versions (GAP_VERSION, GAP_SHA256, GBNP_VERSION, GBNP_SHA256).
include versions.env

# ---- Configuration (can be overridden on the command line, e.g. `make test USE_DOCKER=0`) ----
# USE_DOCKER: 1 = the commands are run in the Docker image; 0 = they are run on the host.
# MIN_CHECKS: the minimum number of verification lines (": true") expected from each notebook.
# JUPYTER_PORT: the first host port that `make jupyter` and `make notebook` try (the next free port is
# used if it is busy).
# FOREGROUND: 1 = `make jupyter` and `make notebook` keep the server in the terminal instead of
# starting it in the background.
# NB: the notebook of `make bg`, `make follow` and `make cancel` (name, notebook/name.ipynb or
# gap/name.g); it can be omitted when the project has only one notebook (or only one job).
# JOB_TIMEOUT: seconds after which a job of `make bg` is stopped and counted as failed (0 = no limit).
# (No comments are placed on the assignment lines: Make would keep the trailing blanks.)
USE_DOCKER ?= 1
IMAGE_NAME ?= diagonal-thesis
MIN_CHECKS ?= 1
JUPYTER_PORT ?= 8888
FOREGROUND ?= 0
NB ?=
JOB_TIMEOUT ?= 0

# ---- Discovered inputs ----
NOTEBOOKS := $(sort $(wildcard notebook/*.ipynb))
GAP_FILES := $(patsubst notebook/%.ipynb,gap/%.g,$(NOTEBOOKS))
TEX_FILES := $(sort $(wildcard tex/*.tex))
PDF_FILES := $(patsubst tex/%.tex,build/pdf/%.pdf,$(TEX_FILES))
TEX_INPUTS := $(wildcard tex/* tex/*/*)

# ---- Docker image ----
# The tag is derived from the content of everything that defines the image, so that a
# change of the Dockerfile, of versions.env or of the installation scripts yields a new
# image automatically, and an unchanged definition never triggers a rebuild.
IMAGE_INPUTS := Dockerfile versions.env $(sort $(filter-out %/__pycache__,$(wildcard scripts/docker/*)))
IMAGE_HASH := $(shell cat $(IMAGE_INPUTS) | (sha256sum 2>/dev/null || shasum -a 256) | cut -c1-12)
IMAGE := $(IMAGE_NAME):$(IMAGE_HASH)

JOB_NATIVE := $(if $(filter 1,$(USE_DOCKER)),0,1)

ifeq ($(USE_DOCKER),1)
RUN := docker run --rm -u $(shell id -u):$(shell id -g) -e HOME=/tmp -e GITHUB_TOKEN \
       -v "$(CURDIR)":/work -w /work $(IMAGE)
IMAGE_DEP := image
else
RUN :=
IMAGE_DEP :=
endif

# ---- Per-file targets, generated from the discovered inputs ----
CHECK_GAP_TARGETS := $(patsubst notebook/%.ipynb,check-gap/%,$(NOTEBOOKS))
EXECUTE_TARGETS := $(patsubst notebook/%.ipynb,execute/%,$(NOTEBOOKS))
CHECK_OUTPUT_TARGETS := $(patsubst notebook/%.ipynb,check-outputs/%,$(NOTEBOOKS))
KERNEL_TARGETS := $(patsubst notebook/%.ipynb,test-kernel/%,$(NOTEBOOKS))

.PHONY: slides slides-init help all test check gap pdf image rebuild-image shell jupyter notebook url stop logs bg follow jobs cancel info print-image \
        hooks unhooks test-scripts test-notebooks test-kernel check-gap execute check-outputs \
        check-versions update-versions lock todo release-check clean distclean \
        $(CHECK_GAP_TARGETS) $(EXECUTE_TARGETS) $(CHECK_OUTPUT_TARGETS) $(KERNEL_TARGETS)

help: ## The available targets are listed
	@echo "Targets (USE_DOCKER=$(USE_DOCKER), image $(IMAGE)):"
	@grep -h -E '^[a-zA-Z0-9_-]+:.*## ' $(firstword $(MAKEFILE_LIST)) | sed -E 's/^([a-zA-Z0-9_-]+):.*## (.*)$$/  \1\t\2/' | expand -t 20

# ---------------------------------------------------------------------------------------
# Image
# ---------------------------------------------------------------------------------------

image: ## The Docker image is built (when it does not exist yet)
	@if docker image inspect $(IMAGE) >/dev/null 2>&1; then \
	    echo "image $(IMAGE) is already present"; \
	else \
	    echo "building image $(IMAGE) (GAP $(GAP_VERSION), GBNP $(GBNP_VERSION)); this takes a while the first time"; \
	    docker build --build-arg GAP_VERSION=$(GAP_VERSION) --build-arg GAP_SHA256=$(GAP_SHA256) \
	                 --build-arg GBNP_VERSION=$(GBNP_VERSION) --build-arg GBNP_SHA256=$(GBNP_SHA256) \
	                 -t $(IMAGE) -t $(IMAGE_NAME):latest . ; \
	fi

rebuild-image: ## The Docker image is rebuilt from scratch (base image and apt packages are refreshed)
	docker build --pull --no-cache \
	    --build-arg GAP_VERSION=$(GAP_VERSION) --build-arg GAP_SHA256=$(GAP_SHA256) \
	    --build-arg GBNP_VERSION=$(GBNP_VERSION) --build-arg GBNP_SHA256=$(GBNP_SHA256) \
	    -t $(IMAGE) -t $(IMAGE_NAME):latest .

shell: $(IMAGE_DEP) ## An interactive shell is opened in the image
ifeq ($(USE_DOCKER),1)
	docker run --rm -it -u $(shell id -u):$(shell id -g) -e HOME=/tmp -v "$(CURDIR)":/work -w /work $(IMAGE) bash
else
	$(SHELL)
endif

jupyter: $(IMAGE_DEP) ## JupyterLab is started in the background on localhost (first free port from JUPYTER_PORT); the link is printed
ifeq ($(USE_DOCKER),1)
	@JUPYTER_FOREGROUND=$(FOREGROUND) bash scripts/serve_jupyter.sh start $(IMAGE) lab $(JUPYTER_PORT) "$(CURDIR)"
else
	jupyter lab --no-browser --port=$(JUPYTER_PORT) --ServerApp.root_dir=.
endif

notebook: $(IMAGE_DEP) ## The classic Jupyter Notebook is started in the same way (secondary interface)
ifeq ($(USE_DOCKER),1)
	@JUPYTER_FOREGROUND=$(FOREGROUND) bash scripts/serve_jupyter.sh start $(IMAGE) notebook $(JUPYTER_PORT) "$(CURDIR)"
else
	jupyter notebook --no-browser --port=$(JUPYTER_PORT) --notebook-dir=.
endif

url: ## The link (with the token) of the running Jupyter server is printed
ifeq ($(USE_DOCKER),1)
	@bash scripts/serve_jupyter.sh url $(IMAGE) "$(CURDIR)"
else
	@jupyter server list
endif

stop: ## The running Jupyter server of this project is stopped
ifeq ($(USE_DOCKER),1)
	@bash scripts/serve_jupyter.sh stop $(IMAGE) "$(CURDIR)"
else
	@echo "without Docker the server runs in the terminal: it is stopped with Ctrl-C"
endif

logs: ## The log of the running Jupyter server is shown
ifeq ($(USE_DOCKER),1)
	@bash scripts/serve_jupyter.sh logs $(IMAGE) "$(CURDIR)"
else
	@echo "without Docker the log is the terminal in which the server was started"
endif

# ---------------------------------------------------------------------------------------
# Background runs of a notebook (the equivalent of a detached tmux session, with a .log)
# ---------------------------------------------------------------------------------------

bg: $(IMAGE_DEP) ## A notebook is run in GAP in the background (NB=name); its live log is build/jobs/NAME.log
	@JOB_NATIVE=$(JOB_NATIVE) JOB_TIMEOUT=$(JOB_TIMEOUT) JOB_MIN_CHECKS=$(MIN_CHECKS) \
	    bash scripts/bgjob.sh start $(IMAGE) "$(CURDIR)" "$(NB)"

follow: ## The log of a background run is followed live (NB=name); Ctrl-C detaches, the run goes on
	@bash scripts/bgjob.sh follow "$(CURDIR)" "$(NB)"

jobs: ## The background runs and their state are listed
	@bash scripts/bgjob.sh list "$(CURDIR)"

cancel: ## A background run is stopped (NB=name)
	@bash scripts/bgjob.sh stop "$(CURDIR)" "$(NB)"

info: | $(IMAGE_DEP) ## The versions of all tools are reported
	@$(RUN) python3 scripts/gaprun.py --version
	@$(RUN) bash -c 'latexmk --version | head -n 1; python3 --version; echo "JupyterLab $$(jupyter lab --version)"; echo "Jupyter Notebook $$(jupyter notebook --version)"'

print-image: ## The name of the Docker image is printed
	@echo $(IMAGE)

# ---------------------------------------------------------------------------------------
# Notebooks -> .g files
# ---------------------------------------------------------------------------------------

gap: $(GAP_FILES) ## The .g files are generated from the notebooks

gap/%.g: notebook/%.ipynb scripts/nb2g.py | $(IMAGE_DEP)
	@mkdir -p gap
	$(RUN) python3 scripts/nb2g.py $< -o $@

check-gap: $(CHECK_GAP_TARGETS) ## It is verified that the committed .g files are up to date

$(CHECK_GAP_TARGETS): check-gap/%: | $(IMAGE_DEP)
	@$(RUN) python3 scripts/nb2g.py notebook/$*.ipynb -o gap/$*.g --check

# ---------------------------------------------------------------------------------------
# Notebook outputs (the results stored inside the .ipynb files)
# ---------------------------------------------------------------------------------------

execute: $(EXECUTE_TARGETS) ## The notebooks are executed and the stored outputs are refreshed

$(EXECUTE_TARGETS): execute/%: | $(IMAGE_DEP)
	$(RUN) python3 scripts/nbexec.py notebook/$*.ipynb

check-outputs: $(CHECK_OUTPUT_TARGETS) ## It is verified that the stored outputs agree with a fresh run

$(CHECK_OUTPUT_TARGETS): check-outputs/%: | $(IMAGE_DEP)
	@$(RUN) python3 scripts/nbexec.py notebook/$*.ipynb --check

# ---------------------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------------------

test-scripts: | $(IMAGE_DEP) ## The unit tests of the scripts are run
	$(RUN) python3 -m unittest discover -s tests -v

test-notebooks: $(GAP_FILES) | $(IMAGE_DEP) ## Every notebook is run in GAP and its checks are counted
	@$(if $(GAP_FILES),$(RUN) python3 scripts/gaprun.py --min-checks $(MIN_CHECKS) $(GAP_FILES),echo "no notebooks found in notebook/")

test-kernel: $(KERNEL_TARGETS) ## Every notebook is executed with the Jupyter kernel (gapcito)

$(KERNEL_TARGETS): test-kernel/%: | $(IMAGE_DEP)
	@mkdir -p build/exec build/logs
	@echo "== executing notebook/$*.ipynb with the Jupyter kernel"
	@$(RUN) jupyter nbconvert --to notebook --execute --ExecutePreprocessor.kernel_name=gapcito \
	    --ExecutePreprocessor.timeout=900 --output-dir build/exec notebook/$*.ipynb \
	    > build/logs/$*.kernel.log 2>&1 \
	    || { tail -n 30 build/logs/$*.kernel.log; exit 1; }
	@$(RUN) python3 scripts/nbcheck.py --min-checks $(MIN_CHECKS) build/exec/$*.ipynb

test: test-scripts check-gap test-notebooks check-outputs test-kernel ## All tests are run (scripts, .g files, notebooks, Jupyter kernel)

# ---------------------------------------------------------------------------------------
# TeX
# ---------------------------------------------------------------------------------------

pdf: $(PDF_FILES) ## Every tex/*.tex that is present is compiled to build/pdf/*.pdf
	@$(if $(TEX_FILES),,echo "no TeX sources in tex/ (the notes are kept locally and are not part of the repository): nothing to compile")

build/pdf/%.pdf: tex/%.tex $(TEX_INPUTS) | $(IMAGE_DEP)
	@mkdir -p build/pdf build/tex build/logs
	@echo "== compiling $<"
	@$(RUN) latexmk -pdf -interaction=nonstopmode -halt-on-error -file-line-error \
	    -outdir=build/pdf -auxdir=build/tex $< > build/logs/$*.latexmk.log 2>&1 \
	    || { tail -n 40 build/logs/$*.latexmk.log; $(RUN) python3 scripts/texlog.py build/tex/$*.log; exit 1; }
	@$(RUN) python3 scripts/texlog.py build/tex/$*.log --pdf $@

# ---------------------------------------------------------------------------------------
# Everything
# ---------------------------------------------------------------------------------------

check: test pdf ## The complete validation is run: tests and TeX compilation (as in CI)

all: gap pdf ## The .g files and the PDFs are brought up to date

# ---------------------------------------------------------------------------------------
# Presentations (reveal.js slides made from a notebook)
# ---------------------------------------------------------------------------------------

# SKIP: sections to hide, for example SKIP=5,6 (the headings that start with "5." and "6.").
SKIP ?=
SLIDES_NB := $(if $(NB),$(if $(wildcard $(NB)),$(NB),notebook/$(basename $(notdir $(NB))).ipynb),$(if $(filter 1,$(words $(NOTEBOOKS))),$(NOTEBOOKS),))

slides-init: | $(IMAGE_DEP) ## Slide types are proposed and written into a notebook (NB=name, SKIP=5,6); then edit them in JupyterLab
	@test -n "$(SLIDES_NB)" || { echo "there are several notebooks: say which one, for example: make slides-init NB=name"; exit 1; }
	@test -f "$(SLIDES_NB)" || { echo "notebook not found: $(SLIDES_NB)"; exit 1; }
	@$(RUN) python3 scripts/nbslides.py "$(SLIDES_NB)" --init $(if $(SKIP),--skip-sections $(SKIP))

slides: | $(IMAGE_DEP) ## A static presentation (a web page to hand out) is made from a notebook (NB=name, SKIP=5,6)
	@test -n "$(SLIDES_NB)" || { echo "there are several notebooks: say which one, for example: make slides NB=name"; exit 1; }
	@test -f "$(SLIDES_NB)" || { echo "notebook not found: $(SLIDES_NB)"; exit 1; }
	@$(RUN) python3 scripts/nbslides.py "$(SLIDES_NB)" --html $(if $(SKIP),--skip-sections $(SKIP))
	@echo "Open it with:  xdg-open slides/$(basename $(notdir $(SLIDES_NB)))_deck.slides.html"

# ---------------------------------------------------------------------------------------
# Git hooks
# ---------------------------------------------------------------------------------------

hooks: ## The git hooks are installed (pre-commit: .g files follow the notebooks; pre-push: the checks of CI are run)
	@git rev-parse --git-dir >/dev/null 2>&1 || { echo "this directory is not a git repository"; exit 1; }
	@chmod +x scripts/git-hooks/*
	@git config core.hooksPath scripts/git-hooks
	@echo "git hooks installed (core.hooksPath = scripts/git-hooks):"
	@echo "  pre-commit  the .g file of every notebook is regenerated and added to the commit"
	@echo "  pre-push    the pushed commit is checked as CI does it (make test); git push --no-verify skips it"

unhooks: ## The git hooks are uninstalled
	@git config --unset core.hooksPath || true
	@echo "git hooks uninstalled"

# ---------------------------------------------------------------------------------------
# Versions
# ---------------------------------------------------------------------------------------

check-versions: | $(IMAGE_DEP) ## It is verified whether newer releases of GAP or GBNP exist
	$(RUN) python3 scripts/latest_versions.py --check

update-versions: | $(IMAGE_DEP) ## versions.env is updated to the latest GAP and GBNP releases
	$(RUN) python3 scripts/latest_versions.py --update
	@echo "Run 'make check' to validate the new versions (a new image is built automatically)."

lock: | $(IMAGE_DEP) ## scripts/docker/requirements.lock is regenerated from requirements.txt
	$(RUN) bash scripts/docker/lock_requirements.sh
	@echo "Run 'make check' to validate the new versions (a new image is built automatically)."

# ---------------------------------------------------------------------------------------
# Releases
# ---------------------------------------------------------------------------------------

todo: | $(IMAGE_DEP) ## The placeholders and the to-do markers that are still in the repository are listed
	@$(RUN) python3 scripts/release.py todo

release-check: | $(IMAGE_DEP) ## It is verified that a release is ready (no placeholders; CITATION.cff and CHANGELOG.md agree)
	@$(RUN) python3 scripts/release.py check

# ---------------------------------------------------------------------------------------
# Cleaning
# ---------------------------------------------------------------------------------------

clean: ## The build directory (PDFs, auxiliary files, logs) is removed
	rm -rf build

distclean: clean ## The build directory and the Docker images of the project are removed
	-docker rmi $$(docker images -q $(IMAGE_NAME) | sort -u) 2>/dev/null
