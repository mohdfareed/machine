"""Load ready-to-use machine configuration."""

import importlib.util
from pathlib import Path
from types import ModuleType

from app.config.discovery import SCRIPT_SUFFIXES, list_modules, list_scripts
from app.config.models import (
    Configuration,
    FileMapping,
    Machine,
    Module,
    Package,
    PackageSource,
    PkgManager,
    Platform,
)
from app.config.validation import validate_configuration, validate_package
from app.runtime import env as machine_env

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Machine Configuration
# ═════════════════════════════════════════════════════════════════════════════


def load_machine(
    machine_id: str,
    module_names: list[str] | None = None,
    *,
    validate: bool = False,
) -> Configuration:
    """Resolve native-platform inputs, optionally checking declarations and sources."""
    config_dir = machine_env.ROOT / "config"
    machine_dir = config_dir / "machines" / machine_id
    machine = _load_manifest(machine_dir / "machine.py")
    env = machine_env.build_env(machine_id, machine.env)

    modules = _load_modules(machine.modules, module_names)
    sources = {_module_path(name).parent: module for name, module in modules.items()}

    # Keep conventional overrides for the selected modules.
    overrides: list[FileMapping] = []

    for module in sources.values():
        for override in module.overrides:
            if not override.applies_to(machine_env.PLATFORM):
                continue

            local_file = machine_dir / override.source
            if not local_file.exists():
                continue

            overrides.append(
                FileMapping(
                    source=local_file,
                    target=override.target,
                    mode=override.mode,
                    platforms=override.platforms,
                )
            )

    files = [file for source in sources.values() for file in source.files] + overrides
    packages = [package for source in sources.values() for package in source.packages]
    scripts = [script for directory in sources for script in list_scripts(directory / "scripts")]

    # Explicit machine choices take precedence over all conventional overrides.
    if not module_names:
        files.extend(machine.files)
        packages.extend(machine.packages)
        scripts.extend(list_scripts(machine_dir / "scripts"))

    configuration = Configuration(
        env=env,
        pkg_managers=list(_PLATFORM_MANAGERS[machine_env.PLATFORM]),
        modules=list(modules),
        files=_resolve_files(files),
        packages=_resolve_packages(packages, validate=validate),
        scripts=_resolve_scripts(scripts),
    )
    if validate:
        validate_configuration(configuration)
    return configuration


# ═════════════════════════════════════════════════════════════════════════════
# MARK: Module Resolution
# ═════════════════════════════════════════════════════════════════════════════


def _load_manifest(path: Path) -> Machine:
    machine = getattr(_import_py(path), "manifest", None)
    if not isinstance(machine, Machine):
        raise TypeError(f"{path} must export 'manifest' as {Machine.__name__}")
    for file in machine.files:
        file.source = path.parent / file.source
    return machine


def _module_path(name: str) -> Path:
    config = machine_env.ROOT / "config"
    if name == "system":
        return config / "system" / "system.py"
    return config / "modules" / Path(*name.split(".")) / "module.py"


def _load_module(path: Path) -> Module | None:
    module = getattr(_import_py(path), "module", None)
    if not isinstance(module, Module):
        raise TypeError(f"{path} must export 'module' as {Module.__name__}")
    if not module.applies_to(machine_env.PLATFORM):
        return None

    for file in module.files:
        file.source = path.parent / file.source

    return module


def _load_modules(
    selections: list[ModuleType],
    module_names: list[str] | None = None,
) -> dict[str, Module]:
    available = list_modules()
    resolved: dict[str, Module] = {}
    dependencies: dict[str, list[str]] = {}
    skipped: set[str] = set()
    visiting: list[str] = []

    def _add(name: str) -> None:
        if name in resolved or name in skipped:
            return
        if name in visiting:
            raise ValueError(f"Circular module dependency: {' -> '.join([*visiting, name])}")

        # Skip the entire branch before following platform-specific dependencies.
        module = _load_module(_module_path(name))
        if module is None:
            skipped.add(name)
            return

        # Resolve prerequisites before recording this module.
        visiting.append(name)
        dependencies[name] = _expand_modules(_reference_names(module.depends), available)
        for dependency in dependencies[name]:
            _add(dependency)
        visiting.pop()
        resolved[name] = module

    # Resolve the baseline first, sharing prerequisites with selected modules.
    if "system" in available and (not module_names or "system" in module_names):
        _add("system")

    # System-only deployments need no other machine modules.
    if module_names and set(module_names) == {"system"}:
        selections = []

    for name in _expand_modules(_reference_names(selections), available):
        _add(name)

    if not module_names:
        return resolved

    # Dependents come last. Walking backwards includes transitive prerequisites
    # without expanding groups again against a platform-filtered catalog.
    selected = set(_expand_modules(module_names, list(resolved)))
    for name in reversed(resolved):
        if name in selected:
            selected.update(dependencies[name])
    return {name: module for name, module in resolved.items() if name in selected}


def _reference_names(references: list[ModuleType]) -> list[str]:
    names: list[str] = []
    for reference in references:
        if not reference.__name__.startswith("config.modules."):
            raise ValueError(f"Expected a config module or group: {reference.__name__}")
        names.append(reference.__name__.removeprefix("config.modules."))

    return names


def _expand_modules(selections: list[str], available: list[str]) -> list[str]:
    expanded: list[str] = []
    for selection in selections:
        matches = [
            name for name in available if name == selection or name.startswith(selection + ".")
        ]

        if not matches:
            raise FileNotFoundError(f"No module or group: {selection}")
        expanded.extend(matches)

    return list(dict.fromkeys(expanded))


# ═════════════════════════════════════════════════════════════════════════════
# MARK: Package Resolution
# ═════════════════════════════════════════════════════════════════════════════

_PLATFORM_MANAGERS: dict[Platform, tuple[PkgManager, ...]] = {
    Platform.MAC: (PkgManager.BREW, PkgManager.MAS),
    Platform.WIN: (PkgManager.WINGET, PkgManager.SCOOP),
    Platform.WSL: (PkgManager.BREW,),
}

_PLATFORM_SOURCES: dict[Platform, tuple[PackageSource, ...]] = {
    Platform.MAC: ("cask", "brew", "mas"),
    Platform.WSL: ("brew",),
    Platform.WIN: ("winget", "scoop"),
}


def _resolve_packages(packages: list[Package], *, validate: bool) -> list[Package]:
    resolved: list[Package] = []
    preferred = _PLATFORM_SOURCES[machine_env.PLATFORM]

    for package in packages:
        if validate:
            validate_package(package)
        if not package.applies_to(machine_env.PLATFORM):
            continue
        sources = package.sources
        applicable: list[PackageSource] = [source for source in preferred if source in sources]
        if not applicable and not package.cmd:
            continue

        package.selected_source = applicable[0] if applicable else None
        package.name = package.name.strip()
        if not package.name and package.selected_source is not None:
            package.name = str(next(iter(sources.values())))
        resolved.append(package)

    return resolved


# ═════════════════════════════════════════════════════════════════════════════
# MARK: File and Script Resolution
# ═════════════════════════════════════════════════════════════════════════════


def _resolve_files(files: list[FileMapping]) -> list[FileMapping]:
    # Later overrides replace earlier mappings before source validation.
    targets: dict[Path, FileMapping] = {}
    for file in files:
        if not file.applies_to(machine_env.PLATFORM):
            continue

        file.target = file.target.expanduser()
        if not file.target.is_absolute():
            raise ValueError(f"Configured path must be absolute: {file.target}")
        targets[file.target] = file

    return list(targets.values())


def _resolve_scripts(scripts: list[Path]) -> list[Path]:
    tags = {
        ".mac": Platform.MAC,
        ".unix": Platform.UNIX,
        ".win": Platform.WIN,
        ".wsl": Platform.WSL,
    }

    resolved: list[Path] = []
    for path in dict.fromkeys(scripts):
        if path.suffix.lower() not in SCRIPT_SUFFIXES or path.stem.startswith("_"):
            continue
        if path.suffix.lower() == ".sh" and machine_env.PLATFORM.is_a(Platform.WIN):
            continue

        platforms = [tags[suffix.lower()] for suffix in path.suffixes if suffix.lower() in tags]
        if platforms and not any(machine_env.PLATFORM.is_a(platform) for platform in platforms):
            continue

        resolved.append(path)
    return resolved


# ═════════════════════════════════════════════════════════════════════════════
# MARK: Declaration Helpers
# ═════════════════════════════════════════════════════════════════════════════


def _import_py(path: Path) -> ModuleType:
    if not path.is_file():
        raise FileNotFoundError(f"No declaration: {path}")

    name = ".".join(path.relative_to(machine_env.ROOT).with_suffix("").parts)
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise ImportError(f"Cannot load: {path}")

    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module
