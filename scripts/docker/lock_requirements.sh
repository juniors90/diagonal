#!/usr/bin/env bash
# Resolve requirements.txt in a throw-away virtual environment and write the exact versions of
# all installed packages (transitive dependencies included) to requirements.lock.
# Run with `make lock`; network access is required.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

python3 -m venv "${work}/venv"
"${work}/venv/bin/pip" install --quiet --no-cache-dir --upgrade pip
"${work}/venv/bin/pip" install --quiet --no-cache-dir -r "${here}/requirements.txt"

{
    echo "# GENERATED FILE - DO NOT EDIT BY HAND (regenerate with \`make lock\`)."
    echo "# Exact versions resolved from requirements.txt with $(python3 --version)."
    "${work}/venv/bin/pip" freeze --all | grep -v -E '^pip=='
} > "${here}/requirements.lock"

echo "wrote ${here}/requirements.lock"
