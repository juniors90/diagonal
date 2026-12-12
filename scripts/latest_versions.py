#!/usr/bin/env python3
"""Look up the latest releases of GAP and GBNP and keep ``versions.env`` in sync with them.

``versions.env`` is the single place where the versions used by the Docker image, the
Makefile and the CI workflow are pinned. The checksums are pinned as well, so that every
build downloads exactly the same bytes.

* The GAP checksum is taken from the ``.sha256`` file that is published with the release.
* GBNP publishes no checksum; the release tarball is downloaded once and hashed here.

Usage::

    latest_versions.py              # the pinned and the latest versions are shown
    latest_versions.py --check      # exit status 1 when a newer release exists
    latest_versions.py --update     # versions.env is rewritten with the latest releases

Set ``GITHUB_TOKEN`` to avoid the rate limit of the unauthenticated GitHub API.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Callable, Dict, List

GAP_REPOSITORY = "gap-system/gap"
GBNP_REPOSITORY = "gap-packages/gbnp"
KEYS = ("GAP_VERSION", "GAP_SHA256", "GBNP_VERSION", "GBNP_SHA256")
SHA256 = re.compile(r"\b[0-9a-fA-F]{64}\b")
ASSIGNMENT = re.compile(r"^([A-Z][A-Z0-9_]*)=(.*)$")


class VersionLookupError(Exception):
    """A release or a checksum could not be determined."""


# ---------------------------------------------------------------------------
# Pure helpers (unit-tested)
# ---------------------------------------------------------------------------

def parse_env(text: str) -> Dict[str, str]:
    """Return the ``KEY=VALUE`` assignments of an env file; comments and blank lines are skipped."""
    values = {}
    for line in text.splitlines():
        match = ASSIGNMENT.match(line.strip())
        if match:
            values[match.group(1)] = match.group(2).strip()
    return values


def render_env(text: str, values: Dict[str, str]) -> str:
    """Return ``text`` with the given keys replaced, all comments and the order being preserved."""
    pending = dict(values)
    lines = []
    for line in text.splitlines():
        match = ASSIGNMENT.match(line.strip())
        if match and match.group(1) in pending:
            lines.append("%s=%s" % (match.group(1), pending.pop(match.group(1))))
        else:
            lines.append(line)
    if pending:
        raise VersionLookupError("keys not present in the env file: %s" % ", ".join(sorted(pending)))
    return "\n".join(lines) + "\n"


def strip_tag(tag: str) -> str:
    """Convert a release tag such as ``v4.16.1`` into a version such as ``4.16.1``."""
    return tag[1:] if tag[:1] in ("v", "V") else tag


def parse_sha256(text: str) -> str:
    """Extract the first SHA-256 digest from the text of a ``.sha256`` file."""
    match = SHA256.search(text)
    if match is None:
        raise VersionLookupError("no SHA-256 digest found in the checksum file")
    return match.group(0).lower()


def version_key(version: str) -> tuple:
    """Return a sortable key for versions such as ``4.16.1``."""
    return tuple(int(part) if part.isdigit() else 0 for part in re.split(r"[.\-]", version))


def gap_urls(version: str) -> Dict[str, str]:
    """Return the download URLs of a GAP release."""
    base = "https://github.com/%s/releases/download/v%s/gap-%s.tar.gz" % (GAP_REPOSITORY, version, version)
    return {"tarball": base, "sha256": base + ".sha256"}


def gbnp_url(version: str) -> str:
    """Return the download URL of a GBNP release tarball."""
    return "https://github.com/%s/releases/download/v%s/gbnp-%s.tar.gz" % (GBNP_REPOSITORY, version, version)


# ---------------------------------------------------------------------------
# Network access (injected in the tests)
# ---------------------------------------------------------------------------

def _request(url: str) -> urllib.request.Request:
    headers = {"User-Agent": "diagonal-thesis-version-check", "Accept": "application/vnd.github+json"}
    token = os.environ.get("GITHUB_TOKEN")
    if token and url.startswith("https://api.github.com/"):
        headers["Authorization"] = "Bearer " + token
    return urllib.request.Request(url, headers=headers)


def fetch_json(url: str) -> Dict:
    """Download and decode a JSON document."""
    try:
        with urllib.request.urlopen(_request(url), timeout=60) as response:
            return json.loads(response.read().decode("utf-8"))
    except (urllib.error.URLError, OSError, ValueError) as exc:
        raise VersionLookupError("cannot read %s: %s" % (url, exc))


def fetch_text(url: str) -> str:
    """Download a small text file."""
    try:
        with urllib.request.urlopen(_request(url), timeout=60) as response:
            return response.read().decode("utf-8", errors="replace")
    except (urllib.error.URLError, OSError) as exc:
        raise VersionLookupError("cannot read %s: %s" % (url, exc))


def fetch_sha256(url: str) -> str:
    """Download a file and return the SHA-256 digest of its content."""
    digest = hashlib.sha256()
    try:
        with urllib.request.urlopen(_request(url), timeout=300) as response:
            for block in iter(lambda: response.read(1 << 20), b""):
                digest.update(block)
    except (urllib.error.URLError, OSError) as exc:
        raise VersionLookupError("cannot download %s: %s" % (url, exc))
    return digest.hexdigest()


def latest_version(repository: str, get_json: Callable[[str], Dict]) -> str:
    """Return the version of the latest non-prerelease of a GitHub repository."""
    release = get_json("https://api.github.com/repos/%s/releases/latest" % repository)
    tag = release.get("tag_name")
    if not tag:
        raise VersionLookupError("the latest release of %s has no tag" % repository)
    return strip_tag(tag)


def resolve_latest(get_json: Callable[[str], Dict] = fetch_json,
                   get_text: Callable[[str], str] = fetch_text,
                   get_sha256: Callable[[str], str] = fetch_sha256) -> Dict[str, str]:
    """Return the latest versions and checksums, keyed like ``versions.env``."""
    gap_version = latest_version(GAP_REPOSITORY, get_json)
    gbnp_version = latest_version(GBNP_REPOSITORY, get_json)
    return {
        "GAP_VERSION": gap_version,
        "GAP_SHA256": parse_sha256(get_text(gap_urls(gap_version)["sha256"])),
        "GBNP_VERSION": gbnp_version,
        "GBNP_SHA256": get_sha256(gbnp_url(gbnp_version)),
    }


def outdated(pinned: Dict[str, str], latest: Dict[str, str]) -> List[str]:
    """Return the names of the components for which a newer version than the pinned one exists."""
    result = []
    for name in ("GAP", "GBNP"):
        key = name + "_VERSION"
        if version_key(latest[key]) > version_key(pinned.get(key, "0")):
            result.append(name)
    return result


def main(argv: List[str] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--file", type=Path, default=Path("versions.env"), help="env file (default: versions.env)")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="exit with status 1 when newer releases exist")
    mode.add_argument("--update", action="store_true", help="rewrite the env file with the latest releases")
    args = parser.parse_args(argv)

    text = args.file.read_text(encoding="utf-8")
    pinned = parse_env(text)
    missing = [key for key in KEYS if key not in pinned]
    if missing:
        print("error: %s lacks: %s" % (args.file, ", ".join(missing)), file=sys.stderr)
        return 2
    try:
        latest = resolve_latest()
    except VersionLookupError as exc:
        print("error: %s" % exc, file=sys.stderr)
        return 2

    for name in ("GAP", "GBNP"):
        key = name + "_VERSION"
        flag = "" if latest[key] == pinned[key] else "   <- differs"
        print("%-5s pinned %-8s latest %-8s%s" % (name, pinned[key], latest[key], flag))

    if args.update:
        if all(latest[key] == pinned[key] for key in KEYS):
            print("%s is already up to date" % args.file)
            return 0
        args.file.write_text(render_env(text, latest), encoding="utf-8")
        print("%s updated; run `make check` to validate the new versions" % args.file)
        return 0
    if args.check:
        newer = outdated(pinned, latest)
        if newer:
            print("newer releases are available for: %s" % ", ".join(newer))
            return 1
        print("all pinned versions are current")
    return 0


if __name__ == "__main__":
    sys.exit(main())
