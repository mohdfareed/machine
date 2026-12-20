"""Sync canonical repository changes and refresh the installed CLI."""

from typing import Annotated

import typer

from app.runtime import env, reporting
from app.runtime.shell import query, run

_CANONICAL_REPO_URL = "https://github.com/mohdfareed/machine.git"


def sync(
    dry_run: Annotated[
        bool, typer.Option("-n", "--dry-run", help="Preview changes without applying them.")
    ] = False,
) -> None:
    """Sync main, fast-forward submodules and refresh the CLI."""
    if dry_run:
        reporting.heading("Dry run: no changes will be made.")

    process_env: dict[str, str] = {}
    git = ["git", "-C", str(env.ROOT)]
    reporting.debug(f"Canonical source: {_CANONICAL_REPO_URL} main")

    # Integrate canonical main without discarding local work.
    reporting.heading("Syncing repository")
    run(
        [
            *git,
            "-c",
            "fetch.recurseSubmodules=false",
            "fetch",
            "--no-tags",
            _CANONICAL_REPO_URL,
            "refs/heads/main",
        ],
        env=process_env,
        dry_run=dry_run,
        check=True,
    )
    run(
        [*git, "-c", "submodule.recurse=false", "merge", "--ff-only", "--autostash", "FETCH_HEAD"],
        env=process_env,
        dry_run=dry_run,
        check=True,
    )

    # Read actual conflicts; a successful merge may still leave autostash conflicts.
    result = query([*git, "ls-files", "--unmerged"], env=process_env)
    if result.stdout:
        raise RuntimeError("Could not restore local changes without conflicts")

    # Keep checked-out branches attached and refuse divergent histories.
    run(
        [*git, "-c", "merge.ff=only", "submodule", "update", "--init", "--merge"],
        env=process_env,
        dry_run=dry_run,
        check=True,
    )

    # Refresh the installed entry point.
    reporting.heading("Refreshing CLI")
    run(
        ["uv", "tool", "install", str(env.ROOT), "--editable", "--force"],
        env=process_env,
        dry_run=dry_run,
        check=True,
    )

    reporting.plain("")
    reporting.success("Complete.")
