"""Remember a completed private review locally without storing findings."""

import re
import subprocess
import sys
from pathlib import Path


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def record(base, head):
    if not all(re.fullmatch("[0-9a-f]{40}", sha) for sha in (base, head)):
        raise ValueError("Pass full target and reviewed commit IDs")
    if git("rev-parse", "HEAD") != head or git("status", "--porcelain"):
        raise ValueError("The checkout changed since review")
    ancestor = git("merge-base", base, head)
    if ancestor == head:
        raise ValueError("No change to review")
    directory = Path(git("rev-parse", "--git-common-dir")) / "private-reviews"
    directory.mkdir(mode=0o700, exist_ok=True)
    (directory / f"{ancestor}-{head}").touch(mode=0o600)


if __name__ == "__main__":
    record(*sys.argv[1:])
