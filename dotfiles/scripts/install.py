#!/usr/bin/env python3
"""Preview by default; copy selected desktop components with private backups."""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import shutil
import tempfile

ROOT = Path(__file__).resolve().parents[1]
COMPONENTS = ("shojiwm", "shoji-shell", "walker", "elephant", "ghostty", "portals", "icons", "bin")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="write files; default only prints the plan")
    parser.add_argument("--component", choices=(*COMPONENTS, "session", "sleep-lock"), action="append", help="repeat to select components; default: all")
    parser.add_argument('--rollback', type=Path, metavar='MANIFEST', help='guarded rollback of a scoped session/sleep-lock transaction; no services changed')
    parser.add_argument("--target-home", type=Path, help="stage into an isolated home; ignore XDG directory overrides")
    parser.add_argument("--expect-existing", action="append", default=[], metavar="PATH=SHA256", help="reviewed checksum for an existing session file")
    args = parser.parse_args()
    if args.rollback:
        if args.apply or args.component or args.expect_existing or os.geteuid() == 0:
            parser.error('Rollback must run separately as your desktop user')
        from session_install import rollback
        try:
            rollback(args.rollback)
        except (OSError, ValueError, KeyError) as exc:
            parser.error(str(exc))
        print('Scoped transaction rolled back; no services changed. Review daemon-reload before use.')
        return
    home = args.target_home.resolve() if args.target_home else Path.home()
    config = home / ".config" if args.target_home else Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config")
    data = home / ".local/share" if args.target_home else Path(os.environ.get("XDG_DATA_HOME") or home / ".local/share")
    state = home / ".local/state" if args.target_home else Path(os.environ.get("XDG_STATE_HOME") or home / ".local/state")
    for path in (home, config, data, state):
        if not path.is_absolute() or any(c in str(path) for c in '\n\r\0'):
            parser.error("Home and XDG paths must be absolute and contain no line breaks")
        if path == ROOT or ROOT.is_relative_to(path) and path != home:
            parser.error("XDG targets must not contain the source checkout")
    plan = []
    selected = tuple(dict.fromkeys(args.component or COMPONENTS))
    if any(name in selected for name in ('session', 'sleep-lock')) and len(selected) != 1:
        parser.error("Install session separately from legacy directory components")
    if selected == ('sleep-lock',):
        if args.apply and os.geteuid() == 0:
            parser.error('Run as your desktop user, not root or sudo')
        from sleep_lock_install import sleep_changes
        from session_install import apply_files
        try:
            reviewed = dict(item.rsplit('=', 1) for item in args.expect_existing)
            changes = sleep_changes(ROOT, home, config, reviewed)
            for target in changes:
                print(f'sleep-lock -> {target}')
            if args.apply:
                print(f"Sleep lock manifest: {apply_files(changes, state / 'tab-stack/backups')}")
            else:
                print('Preview only; no files or services changed.')
        except (ValueError, OSError) as exc:
            parser.error(str(exc))
        return
    if selected == ("session",):
        if args.apply and os.geteuid() == 0:
            parser.error("Run as your desktop user, not root or sudo")
        from session_install import session_changes, apply_files
        reviewed = dict(item.rsplit("=", 1) for item in args.expect_existing)
        try:
            changes = session_changes(ROOT, home, config, reviewed)
            for target in changes:
                print(f"session -> {target}")
            if args.apply:
                print(f"Session manifest: {apply_files(changes, state / 'tab-stack/backups')}")
            else:
                print("Preview only; no files or services changed.")
        except (ValueError, OSError) as exc:
            parser.error(str(exc))
        return
    for name in selected:
        if name == "portals":
            plan.append((ROOT / "config/xdg-desktop-portal/shojiwm-portals.conf", config / "xdg-desktop-portal/shojiwm-portals.conf"))
        elif name == "icons":
            plan.append((ROOT / "data/icons/Shoji", data / "icons/Shoji"))
            plan.append((ROOT / "data/icons/shoji-hidden-cursor", data / "icons/shoji-hidden-cursor"))
        elif name == "bin":
            plan.append((ROOT / "bin/codex-resume-ghostty", home / ".local/bin/codex-resume-ghostty"))
        else:
            plan.append((ROOT / "config" / name, config / name))
    for src, dst in plan:
        if dst == ROOT or dst.is_relative_to(ROOT) or ROOT.is_relative_to(dst):
            parser.error("Install targets must be outside the source checkout")
        print(f"{src.relative_to(ROOT)} -> {dst}" + (" (backup existing)" if dst.exists() or dst.is_symlink() else ""))
    if not args.apply:
        print("Preview only. Compile the QML shaders, then pass --apply to install. No services will be restarted.")
        return
    if os.geteuid() == 0:
        parser.error("Run as your desktop user, not root or sudo")
    # Validate prerequisites before moving any existing configuration.
    for src, _ in plan:
        if src.name == "shoji-shell":
            for shader in src.joinpath("shaders").glob("*.frag"):
                if not shader.with_suffix(shader.suffix + ".qsb").is_file():
                    parser.error("Missing QML shader binaries; run scripts/build-shaders.sh first")
            if not src.joinpath("SwitcherInput/libswitcherinputplugin.so").is_file():
                parser.error("Missing switcher input plugin; run scripts/build-switcher-input.sh first")
            shell_binary = Path(os.environ.get("SHOJI_QUICKSHELL") or data / "shoji-shell/quickshell/bin/quickshell")
            if not shell_binary.is_file() or not os.access(shell_binary, os.X_OK):
                parser.error("Missing patched Quickshell; build/install scripts/build-quickshell.sh first (or set SHOJI_QUICKSHELL)")
        if src.name == "shojiwm" and not Path("/usr/lib/shojiwm/packages/shoji_wm").is_dir():
            parser.error("Install the pinned ShojiWM fork and runtime first")
    os.umask(0o077)
    backup_root = state / "tab-stack/backups"
    backup_root.mkdir(parents=True, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix=datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ-"), dir=backup_root))
    manifest = []
    print(f"Backup and restore manifest: {backup}")
    for index, (src, dst) in enumerate(plan):
        previous = backup / str(index)
        exists = dst.exists() or dst.is_symlink()
        entry = {"target": str(dst), "backup": str(previous) if exists else None}
        manifest.append(entry)
        (backup / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
        if exists:
            shutil.move(str(dst), previous)
        dst.parent.mkdir(parents=True, exist_ok=True)
        try:
            if src.is_dir():
                shutil.copytree(src, dst, ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "integrations.env", "wallpapers.json", "wallpaper-groups.json", "live-wallpaper-groups.json", "monitors.json", "shortcuts.json", "deepseek-api-key", "hermes-server", "night-light.json", "idle-sleep.json", "cursor-fx.json", "widget-layouts.json", "node_modules"))
            else:
                shutil.copy2(src, dst)
            if dst == config / "shoji-shell":
                module = dst / "SwitcherInput"
                description = module / "qmldir"
                description.write_text(description.read_text().replace(
                    "@SWITCHER_INPUT_PATH@", json.dumps(str(module), ensure_ascii=False)))
            if dst == config / "shojiwm":
                dst.joinpath("node_modules").mkdir()
                dst.joinpath("node_modules/shoji_wm").symlink_to("/usr/lib/shojiwm/packages/shoji_wm", target_is_directory=True)
            if dst == config / "shojiwm" and previous.is_dir():
                saved_shortcuts = previous / "shortcuts.json"
                if saved_shortcuts.is_file() and not saved_shortcuts.is_symlink():
                    shutil.copy2(saved_shortcuts, dst / "shortcuts.json")
            if dst == config / "shoji-shell" and previous.is_dir():
                for name in ("integrations.env", "wallpapers.json", "wallpaper-groups.json", "live-wallpaper-groups.json", "monitors.json", "deepseek-api-key", "hermes-server", "night-light.json", "idle-sleep.json", "cursor-fx.json", "widget-layouts.json"):
                    old = previous / name
                    if old.is_file() and not old.is_symlink():
                        shutil.copy2(old, dst / name)
            if dst == config / "ghostty":
                file = dst / "config"
                file.write_text(file.read_text().replace("@CONFIG_HOME@", str(config)))
            if dst == config / "elephant":
                file = dst / "files.toml"
                file.write_text('name_pretty = "Файлы и папки"\nsearch_dirs = [' + json.dumps(str(home), ensure_ascii=False) + ']\n')
        except Exception:
            print(f"Installation stopped. Original files, if any, are in {previous}. See manifest.json; no backup was deleted.")
            raise
    print("Installed. Log into ShojiWM when ready; current services and session were not restarted.")


if __name__ == "__main__":
    main()
