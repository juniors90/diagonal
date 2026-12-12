#!/usr/bin/env bash
# Install the system packages listed in apt-packages.txt (next to this script).
# Used by the Dockerfile; it can also be run by hand on a fresh Ubuntu 24.04 system (as root).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DEBIAN_FRONTEND=noninteractive

packages="$(grep -v -E '^[[:space:]]*(#|$)' "${here}/apt-packages.txt" | tr '\n' ' ')"

apt-get update
# shellcheck disable=SC2086  # word splitting of the package list is intended
apt-get install -y --no-install-recommends ${packages}
rm -rf /var/lib/apt/lists/*
