#!/usr/bin/env bash
# The GAP Jupyter kernel is registered as "gapcito" in the active virtual environment.
#
# The kernel is started through the supervised launcher (gapkernel.py) instead of the
# jupyter-kernel-gap script of the JupyterKernel package. The reasons are given in the
# docstring of the launcher: a restarted kernel is bound to the ports of the old one, and
# leftovers of the old kernel made the restart fail with "ZmqBind: Address already in use".
#
# Environment:
#   GAP_HOME   installation prefix of GAP (required)
#   LAUNCHER   path of gapkernel.py (default: /usr/local/share/diagonal/gapkernel.py)
set -euo pipefail

: "${GAP_HOME:?GAP_HOME must be set}"
launcher="${LAUNCHER:-/usr/local/share/diagonal/gapkernel.py}"

if [ ! -f "${launcher}" ]; then
    echo "install_kernel.sh: launcher not found: ${launcher}" >&2
    exit 1
fi

jupyter kernelspec install --sys-prefix --name gapcito "${GAP_HOME}/pkg/jupyterkernel/etc/jupyter"

# The kernel command of the specification is replaced; everything else (display name,
# language, CodeMirror mode, interrupt mode) is kept as it is shipped with the package.
python3 - "${launcher}" <<'PY'
import json
import os
import sys

launcher = sys.argv[1]
path = os.path.join(sys.prefix, "share", "jupyter", "kernels", "gapcito", "kernel.json")
with open(path, encoding="utf-8") as handle:
    spec = json.load(handle)
spec["argv"] = [os.path.join(sys.prefix, "bin", "python3"), launcher, "{connection_file}"]
with open(path, "w", encoding="utf-8") as handle:
    json.dump(spec, handle, indent=1)
print("kernel gapcito registered:", " ".join(spec["argv"]))
PY
