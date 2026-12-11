#!/usr/bin/env python3
"""Bump our codex pin by running llm-agents.nix's own updater against it.

Runs in a writable copy of the locked llm-agents input, so the pin is computed
with exactly the recipe that default.nix overrides.
"""

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent.parent / "scripts"))

from updater import load_hashes, save_hashes, should_update

HASHES_FILE = Path(__file__).parent / "hashes.json"
REPO_ROOT = Path(__file__).parent.parent.parent
UPSTREAM_PIN = Path("packages/codex/hashes.json")


def locked_upstream_source() -> Path:
    out = subprocess.run(
        ["nix", "flake", "archive", "--json", "--no-write-lock-file", str(REPO_ROOT)],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    return Path(json.loads(out)["inputs"]["llm-agents"]["path"])


def main() -> None:
    ours = load_hashes(HASHES_FILE)
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp) / "llm-agents"
        shutil.copytree(locked_upstream_source(), work, symlinks=True)
        subprocess.run(["chmod", "-R", "u+w", str(work)], check=True)

        upstream = load_hashes(work / UPSTREAM_PIN)
        print(f"Ours: {ours['version']}, llm-agents: {upstream['version']}", flush=True)
        start = ours if should_update(upstream["version"], ours["version"]) else upstream
        save_hashes(work / UPSTREAM_PIN, start)

        subprocess.run([sys.executable, str(work / "packages/codex/update.py")], cwd=work, check=True)
        result = load_hashes(work / UPSTREAM_PIN)

    if result != start:
        save_hashes(HASHES_FILE, result)
        print(f"Pinned codex {result['version']}")
    elif start is upstream:
        print("llm-agents.nix is up to date; default.nix uses its build")


if __name__ == "__main__":
    main()
