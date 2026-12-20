"""CLI lifecycle regression tests."""

import os
import subprocess
from contextlib import nullcontext
from pathlib import Path

import pytest
import typer
from app import cli
from app.cli import deploy, entry, info, sync, upgrade
from app.config import models, validation
from app.config.models import PkgManager, Platform
from app.runtime import env
from typer.testing import CliRunner


def git(root: Path, *args: str) -> str:
    return subprocess.run(
        ["git", "-C", str(root), *args], check=True, capture_output=True, text=True
    ).stdout.strip()


@pytest.fixture
def sync_repos(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    # Exercise real Git history without user identities, hooks, or network access.
    for name in tuple(os.environ):
        if name.upper().startswith("GIT_"):
            monkeypatch.delenv(name)
    monkeypatch.setenv("GIT_CONFIG_GLOBAL", os.devnull)
    monkeypatch.setenv("GIT_CONFIG_NOSYSTEM", "1")
    for role in ("AUTHOR", "COMMITTER"):
        monkeypatch.setenv(f"GIT_{role}_NAME", "Sync Test")
        monkeypatch.setenv(f"GIT_{role}_EMAIL", "sync@example.com")
    canonical = tmp_path / "canonical"
    canonical.mkdir()
    git(canonical, "init", "-b", "main")
    (canonical / "config.txt").write_text("original\n")
    git(canonical, "add", ".")
    git(canonical, "commit", "-m", "Initial config")
    checkout = tmp_path / "checkout"
    git(tmp_path, "clone", str(canonical), str(checkout))
    # A fork's origin may be unrelated or unavailable; sync must ignore it.
    git(checkout, "remote", "set-url", "origin", str(tmp_path / "unavailable-fork"))
    monkeypatch.setattr(env, "ROOT", checkout)
    monkeypatch.setattr(sync, "_CANONICAL_REPO_URL", str(canonical))
    monkeypatch.setenv("HOME", str(tmp_path / "home"))
    monkeypatch.setenv("USERPROFILE", str(tmp_path / "home"))
    monkeypatch.setenv("XDG_CONFIG_HOME", str(tmp_path / "config"))

    def run(cmd, **kwargs):
        if kwargs["dry_run"]:
            return None
        if cmd[0] != "git":
            return subprocess.CompletedProcess(cmd, 0, stdout=b"")

        result = subprocess.run(cmd, capture_output=True)
        if kwargs.get("check") and result.returncode != 0:
            raise RuntimeError("Command failed")
        return result

    monkeypatch.setattr(sync, "run", run)
    return canonical, checkout


@pytest.fixture
def sync_submodule(sync_repos, tmp_path, monkeypatch):
    canonical, checkout = sync_repos
    source = tmp_path / "submodule-source"
    source.mkdir()
    git(source, "init", "-b", "main")
    (source / "data.txt").write_text("original\n")
    git(source, "add", "data.txt")
    git(source, "commit", "-m", "Initial submodule")
    git(canonical, "-c", "protocol.file.allow=always", "submodule", "add", str(source), "nested")
    git(canonical, "commit", "-am", "Add submodule")
    monkeypatch.setenv("GIT_ALLOW_PROTOCOL", "file")
    return canonical, checkout, source


def test_cli_uses_installed_root_and_restores_caller(tmp_path, monkeypatch):
    checkout = tmp_path / "machine"
    checkout.mkdir()
    monkeypatch.setattr(env, "ROOT", checkout)
    monkeypatch.chdir(tmp_path)
    invoked = []

    def command(**kwargs):
        invoked.append(Path.cwd())

    monkeypatch.setattr(entry, "_create_app", lambda: command)
    entry.main()
    assert invoked == [checkout]
    assert Path.cwd() == tmp_path


def test_sync_initializes_empty_submodule(sync_submodule):
    canonical, checkout, _ = sync_submodule
    sync.sync()
    assert git(checkout / "nested", "rev-parse", "HEAD") == git(
        canonical / "nested", "rev-parse", "HEAD"
    )


def advance_pointer(canonical, source):
    (source / "data.txt").write_text("upstream\n")
    git(source, "commit", "-am", "Upstream work")
    git(canonical / "nested", "-c", "protocol.file.allow=always", "fetch", "origin")
    git(canonical / "nested", "checkout", git(source, "rev-parse", "HEAD"))
    git(canonical, "add", "nested")
    git(canonical, "commit", "-m", "Advance submodule")

    return git(source, "rev-parse", "HEAD")


@pytest.mark.parametrize("attached", [True, False])
def test_sync_fast_forwards_to_recorded_commit(sync_submodule, attached, monkeypatch):
    canonical, checkout, source = sync_submodule
    monkeypatch.chdir(source)
    sync.sync()
    nested = checkout / "nested"
    if attached:
        git(nested, "switch", "main")
    (nested / "extra.txt").write_text("local\n")
    target = advance_pointer(canonical, source)
    # A later push to the submodule must not change which revision gets deployed.
    git(source, "commit", "--allow-empty", "-m", "Not yet selected")
    sync.sync()
    assert git(nested, "rev-parse", "HEAD") == target
    assert git(nested, "branch", "--show-current") == ("main" if attached else "")
    assert (nested / "extra.txt").read_text() == "local\n"


@pytest.mark.parametrize("state", ["modified", "staged", "diverged"])
def test_sync_stops_on_submodule_conflict(sync_submodule, state):
    canonical, checkout, source = sync_submodule
    sync.sync()
    nested = checkout / "nested"
    if state == "diverged":
        git(nested, "commit", "--allow-empty", "-m", "Local work")
    else:
        (nested / "data.txt").write_text("local work\n")
        if state == "staged":
            git(nested, "add", "data.txt")
    before = git(nested, "rev-parse", "HEAD")
    status = git(nested, "status", "--porcelain")
    advance_pointer(canonical, source)

    with pytest.raises(RuntimeError):
        sync.sync()
    assert git(nested, "rev-parse", "HEAD") == before
    assert git(nested, "status", "--porcelain") == status
    if state != "diverged":
        assert (nested / "data.txt").read_text() == "local work\n"


def test_sync_preview_does_not_fetch_submodule(sync_submodule):
    canonical, checkout, source = sync_submodule
    sync.sync()
    nested = checkout / "nested"
    before = git(nested, "rev-parse", "HEAD")
    advance_pointer(canonical, source)
    git(checkout, "-c", "fetch.recurseSubmodules=false", "fetch", str(canonical), "main")
    git(checkout, "merge", "--ff-only", "FETCH_HEAD")
    fetch_head = Path(git(nested, "rev-parse", "--absolute-git-dir")) / "FETCH_HEAD"
    fetch_head.unlink(missing_ok=True)
    sync.sync(dry_run=True)
    assert not fetch_head.exists()
    assert git(nested, "rev-parse", "HEAD") == before


@pytest.mark.parametrize("staged", [True, False])
def test_sync_preserves_ahead_submodule(sync_submodule, staged):
    _, checkout, _ = sync_submodule
    sync.sync()
    nested = checkout / "nested"
    git(nested, "commit", "--allow-empty", "-m", "Local work")
    if staged:
        git(checkout, "add", "nested")
    local_head = git(nested, "rev-parse", "HEAD")
    pointer = git(checkout, "rev-parse", ":nested")
    sync.sync()
    assert git(nested, "rev-parse", "HEAD") == local_head
    assert git(checkout, "rev-parse", ":nested") == pointer


def test_sync_refuses_occupied_uninitialized_submodule(sync_submodule):
    _, checkout, _ = sync_submodule
    nested = checkout / "nested"
    nested.mkdir()
    (nested / "local.txt").write_text("keep\n")
    with pytest.raises(RuntimeError):
        sync.sync()
    assert (nested / "local.txt").read_text() == "keep\n"


def test_sync_submodule_dry_run_does_not_initialize(sync_submodule):
    canonical, checkout, _ = sync_submodule
    git(checkout, "fetch", str(canonical), "main")
    git(checkout, "merge", "--ff-only", "FETCH_HEAD")
    sync.sync(dry_run=True)
    assert not (checkout / "nested" / ".git").exists()


def test_sync_matching_submodule_leaves_edits_alone(sync_submodule):
    _, checkout, _ = sync_submodule
    sync.sync()
    nested = checkout / "nested"
    (nested / "data.txt").write_text("local work\n")
    sync.sync()
    assert (nested / "data.txt").read_text() == "local work\n"


def test_machine_validation_is_case_insensitive(monkeypatch):
    monkeypatch.setattr(cli, "list_machines", lambda: ["homelab", "macbook"])

    assert cli.validate_machine("HOMELAB") == "homelab"
    with pytest.raises(typer.BadParameter):
        cli.validate_machine("unknown")


def test_module_completion_uses_qualified_names_and_groups(monkeypatch):
    monkeypatch.setattr(
        cli, "list_modules", lambda: ["home.editor", "work.editor", "work.terminal.shell"]
    )
    assert [name for name, _ in cli.complete_modules("work")] == [
        "work",
        "work.editor",
        "work.terminal",
        "work.terminal.shell",
    ]
    assert cli.complete_modules("editor") == []


@pytest.mark.parametrize("command", ["deploy", "show"])
def test_machine_selection_is_read_at_invocation(tmp_path, monkeypatch, command):
    env_file = tmp_path / "mc" / "machine"
    env_file.parent.mkdir()
    monkeypatch.setattr(env, "config_dir", lambda: env_file.parent)
    monkeypatch.setenv("MC_ID", "stale")
    monkeypatch.setattr(cli, "list_machines", lambda: ["first", "second"])
    monkeypatch.setattr(info, "list_machines", lambda: ["first", "second"])
    monkeypatch.setattr(deploy, "list_machines", lambda: ["first", "second"])
    monkeypatch.setattr(env, "ROOT", tmp_path)
    selected = []

    def load_machine(machine_id, module_names=None):
        selected.append(machine_id)
        raise RuntimeError("Stop before deployment")

    monkeypatch.setattr(deploy, "load_machine", load_machine)
    monkeypatch.setattr(info, "load_machine", load_machine)
    persisted = []
    monkeypatch.setattr(deploy, "save_machine", lambda machine, env: persisted.append(machine))
    app = entry._create_app()
    runner = CliRunner()

    # A new machine can be selected, then a changed file supplies the next default.
    result = runner.invoke(app, [command], input="invalid\nFIRST\n")
    assert isinstance(result.exception, RuntimeError)
    env_file.write_text("second\n")
    result = runner.invoke(app, [command], input="\n")
    assert isinstance(result.exception, RuntimeError)
    assert selected == ["first", "second"]
    assert persisted == []


def test_sync_restores_local_edits(sync_repos):
    canonical, checkout = sync_repos

    # Change different parts of the same tracked file locally and upstream.
    original = "".join(f"setting {i}\n" for i in range(10))
    (canonical / "config.txt").write_text(original)
    git(canonical, "commit", "-am", "Expand config")
    git(checkout, "fetch", str(canonical), "main")
    git(checkout, "merge", "--ff-only", "FETCH_HEAD")
    (checkout / "config.txt").write_text(original.replace("setting 0", "local edit"))
    (canonical / "config.txt").write_text(original.replace("setting 9", "upstream edit"))
    git(canonical, "commit", "-am", "Update config")
    expected = original.replace("setting 0", "local edit").replace("setting 9", "upstream edit")

    sync.sync()

    assert git(checkout, "rev-parse", "HEAD") == git(canonical, "rev-parse", "HEAD")
    assert (checkout / "config.txt").read_text() == expected


def test_sync_autostash_conflict_preserves_edits(sync_repos):
    canonical, checkout = sync_repos
    (checkout / "config.txt").write_text("local edit\n")
    (canonical / "config.txt").write_text("upstream edit\n")
    git(canonical, "commit", "-am", "Update config")

    with pytest.raises(RuntimeError):
        sync.sync()

    assert git(checkout, "ls-files", "--unmerged")
    assert git(checkout, "show", "stash@{0}:config.txt") == "local edit"


def test_sync_divergence_preserves_commits(sync_repos):
    canonical, checkout = sync_repos
    (checkout / "config.txt").write_text("local commit\n")
    git(checkout, "commit", "-am", "Local change")
    before = git(checkout, "rev-parse", "HEAD")
    (canonical / "config.txt").write_text("upstream commit\n")
    git(canonical, "commit", "-am", "Upstream change")

    with pytest.raises(RuntimeError):
        sync.sync()

    assert git(checkout, "rev-parse", "HEAD") == before


def test_sync_fetch_failure_preserves_checkout(sync_repos, monkeypatch):
    canonical, checkout = sync_repos
    git(checkout, "fetch", str(canonical), "main")
    before = git(checkout, "rev-parse", "HEAD")
    monkeypatch.setattr(sync, "_CANONICAL_REPO_URL", str(canonical / "missing"))

    with pytest.raises(RuntimeError):
        sync.sync()

    assert git(checkout, "rev-parse", "HEAD") == before


def test_sync_dry_run_does_not_fetch(sync_repos):
    _, checkout = sync_repos
    result = CliRunner().invoke(entry._create_app(), ["sync", "--dry-run"])
    assert result.exit_code == 0, result.exception
    assert not (checkout / ".git" / "FETCH_HEAD").exists()


def test_validate_checks_configuration_and_managers_without_deployment(tmp_path, monkeypatch):
    managers = [PkgManager.WINGET, PkgManager.SCOOP]
    machine = tmp_path / "config" / "machines" / "test"
    machine.mkdir(parents=True)
    declaration = machine / "machine.py"
    declaration.write_text(f"from {models.__name__} import Machine\nmanifest = Machine()\n")
    monkeypatch.setattr(env, "PLATFORM", Platform.WIN)
    monkeypatch.setattr(env, "ROOT", tmp_path)
    monkeypatch.setattr(env, "config_dir", lambda: tmp_path / "state")
    monkeypatch.setattr(
        info.reporting, "prompt", lambda *a, **kw: pytest.fail("validation prompted")
    )
    checked = []

    def find_executable(name, *, env):
        assert env["MC_ID"] == "test"
        checked.append(name)
        return name

    monkeypatch.setattr(validation, "find_executable", find_executable)
    runner = CliRunner()
    app = entry._create_app()
    assert runner.invoke(app, ["validate"]).exit_code != 0
    assert runner.invoke(app, ["validate", "-m", "test"]).exit_code == 0
    assert checked == managers
    assert not (tmp_path / "state").exists()

    (tmp_path / "state").mkdir()
    (tmp_path / "state" / "machine").write_text("test\n")
    assert runner.invoke(app, ["validate"]).exit_code == 0
    monkeypatch.setattr(
        validation, "find_executable", lambda name, **kw: None if name == managers[-1] else name
    )
    result = runner.invoke(app, ["validate"])
    assert isinstance(result.exception, FileNotFoundError)
    declaration.write_text(
        f"from {models.__name__} import Machine, Package\n"
        "manifest = Machine(packages=[Package()])\n"
    )
    assert runner.invoke(app, ["validate"]).exit_code != 0


@pytest.mark.parametrize("failed_phase", [None, "init_apps.ps1", "files", "packages"])
def test_filtered_deploy_preserves_phases_and_stops_on_failure(monkeypatch, failed_phase) -> None:
    managers = [models.PkgManager.WINGET, models.PkgManager.SCOOP]
    configuration = models.Configuration(
        pkg_managers=managers,
        modules=["apps"],
        files=[models.FileMapping(source=Path("/source"), target=Path("/target"))],
        scripts=[
            Path("init_apps.ps1"),
            Path("apps.ps1"),
            Path("up_apps.ps1"),
        ],
        packages=[models.Package(name="Example.App", winget="Example.App")],
    )
    configuration.packages[0].selected_source = "winget"
    events = []
    selected_env = {"MC_ID": "test"}
    monkeypatch.setattr(cli, "list_machines", lambda: ["test"])
    configuration.env = selected_env
    monkeypatch.setattr(deploy, "save_machine", lambda machine_id, env: events.append("selected"))

    def load_machine(machine_id, module_names):
        assert machine_id == "test" and module_names == ["apps"]
        events.append("resolved")
        return configuration

    def record(phase):
        events.append(phase)
        if phase == failed_phase:
            raise RuntimeError(f"{phase} failed")

    def setup_managers(declared, *, env, dry_run):
        assert declared == managers and env == selected_env
        record("managers")

    def run_scripts(scripts, *, env, dry_run):
        assert env == selected_env
        for script in scripts:
            record(script.name)

    def install_packages(packages, *, env, dry_run):
        assert env == selected_env
        assert [package.selected_source for package in packages] == ["winget"]
        record("packages")
        return []

    monkeypatch.setattr(deploy, "load_machine", load_machine)
    monkeypatch.setattr(deploy, "deploy_file", lambda mapping, **kwargs: record("files"))
    monkeypatch.setattr(deploy, "elevation_cache", lambda **kwargs: nullcontext())
    monkeypatch.setattr(deploy, "setup_managers", setup_managers)
    monkeypatch.setattr(deploy, "run_scripts", run_scripts)
    monkeypatch.setattr(deploy, "install_packages", install_packages)
    expected = [
        "resolved",
        "selected",
        "managers",
        "init_apps.ps1",
        "files",
        "packages",
        "apps.ps1",
    ]
    if failed_phase:
        with pytest.raises(RuntimeError, match=f"{failed_phase} failed"):
            deploy.deploy(machine="test", module_names=["apps"])
        assert events == expected[: expected.index(failed_phase) + 1]
        return

    deploy.deploy(machine="test", module_names=["apps"])
    assert events == expected


def test_preview_uses_requested_machine_without_saving_or_running(tmp_path, monkeypatch):
    # Keep the real loader and environment builder connected to the command.
    monkeypatch.setattr(env, "ROOT", tmp_path)
    env_file = tmp_path / "mc" / "machine"
    env_file.parent.mkdir()
    env_file.write_text("first\n")
    monkeypatch.setattr(env, "config_dir", lambda: env_file.parent)
    machine_dir = tmp_path / "config" / "machines" / "second"
    machine_dir.mkdir(parents=True)
    (machine_dir / "config").write_text("new config")
    (machine_dir / "machine.py").write_text(
        f"from {models.__name__} import Machine, FileMapping, Package\n"
        f"manifest = Machine(env={{'DEV': {str(tmp_path / 'selected')!r}}}, "
        f"files=[FileMapping(source='config', target={str(tmp_path / 'selected' / 'config')!r})], "
        "packages=[Package(name='mc-test-missing-command', cmd='echo selected-env')])\n"
    )
    seen = []
    from app.deployment import packages

    def command(cmd, *, env, dry_run, **kwargs):
        assert dry_run
        seen.append(env)
        return None

    monkeypatch.setattr(packages, "run", command)
    result = CliRunner().invoke(entry._create_app(), ["deploy", "-n", "-m", "second"])
    assert result.exit_code == 0, result.exception
    assert seen and seen[0]["MC_ID"] == "second"
    assert seen[0]["DEV"] == str(tmp_path / "selected")
    assert env_file.read_text() == "first\n"
    assert sorted(path.name for path in env_file.parent.iterdir()) == ["machine"]
    assert not (tmp_path / "selected").exists()


def test_upgrade_passes_selected_environment_and_stops_on_failure(monkeypatch):
    from app.config.models import Configuration

    selected_env = {"MC_ID": "test"}
    configuration = Configuration(
        scripts=[Path("init_setup.py"), Path("setup.py"), Path("up_setup.py")]
    )
    events = []
    monkeypatch.setattr(upgrade, "get_current_machine", lambda: "test")
    configuration.env = selected_env
    monkeypatch.setattr(upgrade, "load_machine", lambda *args, **kwargs: configuration)

    def managers(managers, *, env, dry_run):
        assert env == selected_env and dry_run
        events.append("managers")

    monkeypatch.setattr(upgrade, "upgrade_managers", managers)

    def packages(packages, *, env, dry_run):
        assert env == selected_env and dry_run
        events.append("packages")
        raise RuntimeError("upgrade failed")

    monkeypatch.setattr(upgrade, "upgrade_packages", packages)
    monkeypatch.setattr(upgrade, "run_scripts", lambda *args, **kwargs: events.append("scripts"))
    result = CliRunner().invoke(entry._create_app(), ["upgrade", "--dry-run"])
    assert isinstance(result.exception, RuntimeError)
    assert str(result.exception) == "upgrade failed"
    assert events == ["managers", "packages"]


def test_show_subcommands_skip_configuration_loading(tmp_path, monkeypatch):
    monkeypatch.setattr(info, "get_current_machine", lambda: "saved-machine")
    monkeypatch.setattr(env, "ROOT", tmp_path)
    monkeypatch.setattr(
        info, "load_machine", lambda *a, **kw: pytest.fail("subcommand loaded configuration")
    )
    monkeypatch.setattr(
        info.reporting, "prompt", lambda *a, **kw: pytest.fail("subcommand prompted for a machine")
    )

    app = entry._create_app()
    runner = CliRunner()
    for command, expected in (
        ("id", "saved-machine"),
        ("home", str(tmp_path)),
    ):
        result = runner.invoke(app, ["show", command])
        assert result.exit_code == 0, result.exception
        assert expected in result.output
