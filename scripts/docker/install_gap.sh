#!/usr/bin/env bash
# Build GAP from source, install the pinned GBNP release over the bundled copy, and build the
# packages with C code that the GAP Jupyter kernel needs (io, crypting, zeromqinterface, json).
#
# Required environment (normally passed as Docker build arguments, see versions.env):
#   GAP_VERSION, GAP_SHA256, GBNP_VERSION, GBNP_SHA256
# Optional environment:
#   GAP_PREFIX  installation directory (default: /opt/gap; GAP is run from its build tree)
#   GAP_BIN_DIR directory that receives the `gap` launcher (default: /usr/local/bin)
#   MAKE_JOBS   number of parallel compilation jobs (default: number of processors)
#
# The downloads are verified against the pinned SHA-256 checksums, so that a build always
# uses exactly the same sources. The script is used by the Dockerfile; it can also be run
# by hand (the build dependencies listed in apt-packages.txt must be present).
set -euo pipefail

: "${GAP_VERSION:?GAP_VERSION is not set (see versions.env)}"
: "${GAP_SHA256:?GAP_SHA256 is not set (see versions.env)}"
: "${GBNP_VERSION:?GBNP_VERSION is not set (see versions.env)}"
: "${GBNP_SHA256:?GBNP_SHA256 is not set (see versions.env)}"

prefix="${GAP_PREFIX:-/opt/gap}"
bin_dir="${GAP_BIN_DIR:-/usr/local/bin}"
jobs="${MAKE_JOBS:-$(nproc)}"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

download() {  # download URL DESTINATION SHA256
    curl -fsSL --retry 5 --retry-delay 3 -o "$2" "$1"
    echo "$3  $2" | sha256sum --check --status \
        || { echo "error: checksum mismatch for $1" >&2; exit 1; }
}

if [ -n "$(ls -A "${prefix}" 2>/dev/null || true)" ]; then
    echo "error: ${prefix} exists and is not empty" >&2
    exit 1
fi

echo "== GAP ${GAP_VERSION}: download and verification"
download "https://github.com/gap-system/gap/releases/download/v${GAP_VERSION}/gap-${GAP_VERSION}.tar.gz" \
         "${work}/gap.tar.gz" "${GAP_SHA256}"
mkdir -p "${prefix}"
tar -xzf "${work}/gap.tar.gz" -C "${prefix}" --strip-components=1

echo "== GAP ${GAP_VERSION}: compilation"
(cd "${prefix}" && ./configure && make -j"${jobs}")

echo "== GBNP ${GBNP_VERSION}: replaces the bundled copy"
download "https://github.com/gap-packages/gbnp/releases/download/v${GBNP_VERSION}/gbnp-${GBNP_VERSION}.tar.gz" \
         "${work}/gbnp.tar.gz" "${GBNP_SHA256}"
find "${prefix}/pkg" -maxdepth 1 -iname 'gbnp*' -exec rm -rf {} +
tar -xzf "${work}/gbnp.tar.gz" -C "${prefix}/pkg"
test -f "${prefix}/pkg/gbnp-${GBNP_VERSION}/PackageInfo.g"

echo "== packages needed by the Jupyter kernel (JupyterKernel, ZeroMQInterface, ...)"
# libzmq3-dev and m4 must be installed (see apt-packages.txt). --strict fails the build if a package fails.
(cd "${prefix}/pkg" && ../bin/BuildPackages.sh --strict io crypting zeromqinterface uuid json)

echo "== launcher"
mkdir -p "${bin_dir}"
printf '#!/bin/sh\nexec "%s/gap" "$@"\n' "${prefix}" > "${bin_dir}/gap"
chmod 755 "${bin_dir}/gap"

echo "== smoke test"
"${bin_dir}/gap" -q -b <<EOF
if GAPInfo.Version <> "${GAP_VERSION}" then
  Print("unexpected GAP version ", GAPInfo.Version, "\n"); QUIT_GAP(3);
fi;
if LoadPackage("GBNP") = fail then
  Print("GBNP cannot be loaded\n"); QUIT_GAP(4);
fi;
if InstalledPackageVersion("GBNP") <> "${GBNP_VERSION}" then
  Print("unexpected GBNP version ", InstalledPackageVersion("GBNP"), "\n"); QUIT_GAP(5);
fi;
for name in [ "JupyterKernel", "ZeroMQInterface", "io", "json", "uuid", "crypting" ] do
  if LoadPackage(name) = fail then
    Print("package ", name, " cannot be loaded\n"); QUIT_GAP(6);
  fi;
od;
Print("GAP ", GAPInfo.Version, ", GBNP ", InstalledPackageVersion("GBNP"),
      ", JupyterKernel ", InstalledPackageVersion("JupyterKernel"), "\n");
QUIT_GAP(0);
EOF
