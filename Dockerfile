# syntax=docker/dockerfile:1
#
# Reproducible toolchain of the thesis project: the latest pinned GAP (built from source),
# the pinned GBNP package, the GAP Jupyter kernel, a Python virtual environment with
# Jupyter Notebook, TeX Live with latexmk, and pandoc with XeLaTeX (PDF export of notebooks).
#
# The image is not built by hand: `make image` (run implicitly by every other target)
# passes the versions of versions.env as build arguments.

FROM ubuntu:24.04

LABEL maintainer="Ferreira Juan David <david.ferreira@mi.unc.edu.ar>"

# Versions and checksums (no defaults: they are taken from versions.env by the Makefile).
ARG GAP_VERSION
ARG GAP_SHA256
ARG GBNP_VERSION
ARG GBNP_SHA256

# ---------------------------------------------------------------------------
# Non-root user (Binder requires uid 1000 and HOME=/home/<user>)
# Ubuntu 24.04 ships a default user "ubuntu" with uid 1000; it is removed first,
# so that the requested uid is free.
# ---------------------------------------------------------------------------
ARG NB_USER=juniors90
ARG NB_UID=1000
ENV USER=${NB_USER} \
    NB_UID=${NB_UID} \
    HOME=/home/${NB_USER}

RUN if id -u ubuntu >/dev/null 2>&1; then userdel --remove ubuntu; fi && \
    useradd --create-home --shell /bin/bash --user-group --comment "Default user" \
            --uid ${NB_UID} ${NB_USER}

# ---------------------------------------------------------------------------
# System dependencies (scripts/docker/apt-packages.txt)
# libzmq3-dev and m4 are required to build ZeroMQInterface (used by JupyterKernel).
# This large layer comes first, so that it is reused when only the GAP versions change.
# ---------------------------------------------------------------------------
COPY scripts/docker/apt-packages.txt scripts/docker/install_packages.sh /usr/local/share/diagonal/
RUN bash /usr/local/share/diagonal/install_packages.sh

# ---------------------------------------------------------------------------
# GAP (version from versions.env, compiled from the verified release tarball)
# The release tarball bundles GBNP, JupyterKernel, ZeroMQInterface, io, json, uuid,
# crypting, francy, jupyterviz, ... GBNP is replaced by the pinned release, and only
# the packages with C code that JupyterKernel needs are compiled.
# ---------------------------------------------------------------------------
COPY scripts/docker/install_gap.sh /usr/local/share/diagonal/
RUN bash /usr/local/share/diagonal/install_gap.sh

# ---------------------------------------------------------------------------
# Make GAP, the GAP Jupyter kernel launcher and the virtual environment visible
# ---------------------------------------------------------------------------
ENV GAP_HOME=/opt/gap \
    JUPYTER_GAP_EXECUTABLE=/opt/gap/gap \
    VIRTUAL_ENV=/opt/venv \
    PATH=/opt/venv/bin:/opt/gap/pkg/jupyterkernel/bin:${PATH}

# The virtual environment and the project mount point belong to the user.
RUN mkdir -p ${VIRTUAL_ENV} /work && chown ${NB_USER}: ${VIRTUAL_ENV} /work

USER ${NB_USER}
WORKDIR ${HOME}

# ---------------------------------------------------------------------------
# Jupyter Notebook and extensions, in a virtual environment (Ubuntu 24.04 does not
# allow installing Python packages system-wide). requirements.txt holds the pins that
# worked in the maintainer's environment; requirements.lock freezes every version.
# ---------------------------------------------------------------------------
COPY --chown=${NB_USER} scripts/docker/requirements.txt scripts/docker/requirements.lock /tmp/requirements/
RUN python3 -m venv ${VIRTUAL_ENV} && \
    pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r /tmp/requirements/requirements.txt -c /tmp/requirements/requirements.lock

# Register the kernel under the name the notebooks were saved with. The kernel and the
# notebook extensions are installed in the virtual environment (--sys-prefix), so that they
# also work when the container runs under another uid (see the Makefile).
# The kernel is started through a supervised launcher (scripts/docker/gapkernel.py): a
# restarted kernel reuses the ports of the old one, and leftovers of the old GAP processes
# made the restart fail with "ZmqBind: Address already in use".
COPY scripts/docker/gapkernel.py scripts/docker/install_kernel.sh /usr/local/share/diagonal/
RUN bash /usr/local/share/diagonal/install_kernel.sh && \
    jupyter nbextensions_configurator enable --sys-prefix && \
    jupyter nbextension install jupyter_nbextensions_configurator --py --sys-prefix && \
    jupyter nbextension install rise --py --sys-prefix && \
    jupyter nbextension enable rise --py --sys-prefix && \
    jupyter nbextension enable jupyter_francy --py --sys-prefix

# Fail the image build right here if the GAP kernel or the notebook stack is broken.
RUN jupyter kernelspec list | grep -q gapcito && \
    echo 'if LoadPackage("JupyterKernel") = fail then FORCE_QUIT_GAP(1); fi; QUIT_GAP(0);' | gap -q -b

# ---------------------------------------------------------------------------
# PDF export of notebooks ("Download as" -> "PDF via LaTeX" in Jupyter, or `jupyter nbconvert
# --to pdf`): nbconvert needs pandoc (Markdown cells) and XeLaTeX. This layer comes last on
# purpose: the layers above, GAP included, are then reused from the build cache. The check
# exports a small notebook, so that a missing LaTeX package fails the build and not the user.
# ---------------------------------------------------------------------------
USER root
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        pandoc texlive-xetex texlive-plain-generic && \
    rm -rf /var/lib/apt/lists/*
COPY scripts/docker/check_pdf_export.sh /usr/local/share/diagonal/
RUN chmod 0755 /usr/local/share/diagonal/check_pdf_export.sh
USER ${NB_USER}
RUN bash /usr/local/share/diagonal/check_pdf_export.sh

# The project is mounted at /work and the commands run as the invoking user (see the Makefile).
WORKDIR /work
CMD ["bash"]