#!/usr/bin/env python3
"""Sync pkgs/ with the latest t2linux/linux-t2-patches.

Writes pkgs/patches.json (patch commit + per-patch hashes, and the kernel.org
release t2linux targets, from its `version` file) and pkgs/extra_config (its
Kconfig list). Stdlib only. Does nothing if the upstream commit is the one
already pinned. Set GITHUB_TOKEN to avoid the anonymous API rate limit.
"""

import base64
import hashlib
import json
import os
import re
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

REPO = "t2linux/linux-t2-patches"
BRANCH = "main"
PATCH_RE = re.compile(r"^\d{4}-.*\.patch$")
PKGS = Path(__file__).resolve().parent / "pkgs"
PATCHES_JSON = PKGS / "patches.json"
EXTRA_CONFIG = PKGS / "extra_config"


def get(url: str, api: bool = False) -> bytes:
    headers = {"User-Agent": "t2-kernel-updater"}
    if api:
        headers["Accept"] = "application/vnd.github+json"
        if token := os.environ.get("GITHUB_TOKEN"):
            headers["Authorization"] = f"Bearer {token}"
    with urllib.request.urlopen(urllib.request.Request(url, headers=headers)) as r:
        return r.read()


def sri(data: bytes) -> str:
    return "sha256-" + base64.b64encode(hashlib.sha256(data).digest()).decode()


def main() -> int:
    rev = json.loads(get(f"https://api.github.com/repos/{REPO}/branches/{BRANCH}", api=True))["commit"]["sha"]
    base_url = f"https://raw.githubusercontent.com/{REPO}/{rev}/"

    current = json.loads(PATCHES_JSON.read_text()) if PATCHES_JSON.exists() else {}
    if current.get("rev") == rev:
        print(f"unchanged: {REPO}@{rev[:12]}, kernel {current['kernel']['version']}")
        return 0

    m = re.search(r"^KVER=(\S+)$", get(base_url + "version").decode(), re.M)
    if not m:
        sys.exit("no KVER= in upstream `version` file")
    version = m.group(1)
    tarball = f"linux/kernel/v{version.split('.')[0]}.x/linux-{version}.tar.xz"
    if current.get("kernel", {}).get("version") == version:
        kernel = current["kernel"]
    else:
        print(f"fetching kernel {version}")
        kernel = {
            "version": version,
            "url": f"mirror://kernel/{tarball}",
            "hash": sri(get(f"https://cdn.kernel.org/pub/{tarball}")),
        }

    contents = json.loads(get(f"https://api.github.com/repos/{REPO}/contents?ref={rev}", api=True))
    names = sorted(e["name"] for e in contents if PATCH_RE.match(e["name"]))
    if not names:
        sys.exit("no patches found upstream")
    with ThreadPoolExecutor(8) as pool:
        hashes = list(pool.map(lambda n: sri(get(base_url + n)), names))

    PATCHES_JSON.write_text(
        json.dumps(
            {
                "rev": rev,
                "base_url": base_url,
                "kernel": kernel,
                "patches": [{"name": n, "hash": h} for n, h in zip(names, hashes)],
            },
            indent=2,
        )
        + "\n"
    )
    EXTRA_CONFIG.write_bytes(get(base_url + "extra_config"))
    print(f"updated: {REPO}@{rev[:12]}, kernel {version}, {len(names)} patches")
    return 0


if __name__ == "__main__":
    sys.exit(main())
