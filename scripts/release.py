#!/usr/bin/env python3
"""Validate, commit, and tag a version release on main."""

import argparse
import os
import sys
from enum import StrEnum
from pathlib import Path

from checks._common import output, run


class Bump(StrEnum):
    """Version component to increment for a release."""

    PATCH = "patch"
    MINOR = "minor"
    MAJOR = "major"


def main(bump: Bump, *, skip_check: bool = False):
    """Bump the version, commit it on main and create an annotated local tag."""
    os.chdir(output("git", "rev-parse", "--show-toplevel"))
    if output("git", "branch", "--show-current") != "main":
        sys.exit("Switch to main before releasing.")
    if output("git", "status", "--porcelain"):
        sys.exit("Commit or stash all changes before releasing.")

    # Validate the release tag.
    version = output("uv", "version", "--bump", bump.value, "--dry-run", "--short")
    tag = f"v{version}"
    if output("git", "tag", "--list", tag):
        sys.exit(f"Tag {tag} already exists.")

    # Bump the app version.
    print(f"\n==> Preparing release {tag}...", flush=True)
    run("uv", "version", "--bump", bump.value, "--no-sync")

    # Use the locked dependencies to check the release before committing it.
    if not skip_check:
        run("uv", "sync", "--dev", "--locked")
        checks = Path(__file__).resolve().with_name("check.py")
        run(sys.executable, str(checks))

    # Commit the release version and create its annotated tag.
    run("git", "add", "--", "pyproject.toml", "uv.lock")
    run("git", "commit", "-m", f"chore: release {tag}")
    run("git", "tag", "-a", tag, "-m", f"Release {tag}")
    print("\nPush with: git push --atomic origin main " + tag)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bump", choices=[item.value for item in Bump])
    parser.add_argument("--skip-check", action="store_true", help="Defer validation to CI.")
    args = parser.parse_args()

    main(Bump(args.bump), skip_check=args.skip_check)
