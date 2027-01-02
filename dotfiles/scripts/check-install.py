#!/usr/bin/env python3
"""Exercise preview, installation and backup preservation in a disposable home."""
from pathlib import Path
import json
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    with tempfile.TemporaryDirectory(prefix="tab-stack-check-") as directory:
        home = Path(directory) / "desktop user"
        home.mkdir()
        args = [sys.executable, str(ROOT / "scripts/install.py"), "--target-home", str(home)]
        subprocess.run(args, check=True, capture_output=True)
        assert not list(home.iterdir()), "Preview wrote files"
        subprocess.run([*args, "--apply"], check=True, capture_output=True)
        config = home / ".config"
        assert config.joinpath("shojiwm/node_modules/shoji_wm").is_symlink()
        assert config.joinpath("shoji-shell/shaders/widget-wave-mask.frag.qsb").is_file()
        assert str(home) in config.joinpath("elephant/files.toml").read_text()
        native = config / "shoji-shell/SwitcherInput"
        assert native.joinpath("libswitcherinputplugin.so").is_file()
        module_description = native.joinpath("qmldir").read_text()
        assert "@SWITCHER_INPUT_PATH@" not in module_description
        smoke = config / "shoji-shell/switcher-input-check.qml"
        smoke.write_text('import QtQuick\nimport Quickshell\nimport "SwitcherInput" as Native\nShellRoot { Component.onCompleted: { Native.InputState.watch(null); console.log("SWITCHER_NATIVE_IMPORT_OK"); Qt.callLater(Qt.quit); } }\n')
        runtime = home / ".runtime"
        runtime.mkdir(mode=0o700)
        import os
        result = subprocess.run(["quickshell", "--no-duplicate", "--path", str(smoke), "--no-color"],
            env=dict(os.environ, QT_QPA_PLATFORM="offscreen", XDG_RUNTIME_DIR=str(runtime)),
            capture_output=True, text=True, timeout=10)
        assert result.returncode == 0 and "SWITCHER_NATIVE_IMPORT_OK" in result.stdout + result.stderr, result.stdout + result.stderr
        local = config / "shoji-shell/integrations.env"
        local.write_text("SHOJI_ENABLE_GITHUB=0\n# local setting\n")
        groups = config / "shoji-shell/wallpaper-groups.json"
        group_state = {"version": 1, "selected": "group_fixture", "groups": [
            {"id": "group_fixture", "name": "Night", "images": ["file:///tmp/wallpaper-groups-fixture/night.png"]}
        ]}
        groups.write_text(json.dumps(group_state) + "\n")
        live_groups = config / "shoji-shell/live-wallpaper-groups.json"
        live_groups.write_text(json.dumps(group_state) + "\n")
        monitors = config / "shoji-shell/monitors.json"
        monitor_state = {"primary": "DP-1", "outputs": [
            {"name": "DP-1", "x": 0, "y": 0, "scale": 1,
             "width": 1920, "height": 1080, "refreshRate": 60}
        ]}
        monitors.write_text(json.dumps(monitor_state) + "\n")
        keyfile = config / "shoji-shell/deepseek-api-key"
        keyfile.write_text("synthetic-key-fixture\n")
        keyfile.chmod(0o600)
        local_profiles = {
            "night-light.json": {"scheduled": True, "start": "22:00", "end": "07:00"},
            "idle-sleep.json": {"enabled": False, "minutes": 5},
            "widget-layouts.json": {"version": 2, "layouts": [{"id": "empty", "name": "Без виджетов", "mode": "preset", "widgets": {}}]},
        }
        for name, value in local_profiles.items():
            config.joinpath("shoji-shell", name).write_text(json.dumps(value) + "\n")
        activity = home / ".local/state/shoji-shell/activity.sqlite3"
        activity.parent.mkdir(parents=True)
        activity.write_bytes(b"synthetic private activity fixture")
        shortcuts = config / "shojiwm/shortcuts.json"
        shortcut_state = {"version": 1, "overrides": {"terminal": "Super+U"},
                          "custom": [{"id": "user-fixture", "title": "Fixture", "shortcut": "Super+Y", "command": "true"}]}
        shortcuts.write_text(json.dumps(shortcut_state) + "\n")
        user_file = config / "ghostty/user-note"
        user_file.write_text("preserve in backup\n")
        subprocess.run([*args, "--apply"], check=True, capture_output=True)
        assert json.loads(shortcuts.read_text()) == shortcut_state, "Reinstall lost shortcut settings"
        for name in ("Shortcuts.qml", "ShortcutManager.qml"):
            assert config.joinpath("shoji-shell", name).is_file()
        assert config.joinpath("shojiwm/src/shortcut-model.ts").is_file()
        assert "local setting" in local.read_text()
        assert json.loads(groups.read_text()) == group_state, "Reinstall lost wallpaper groups"
        assert json.loads(live_groups.read_text()) == group_state, "Reinstall lost live wallpaper groups"
        assert config.joinpath("shoji-shell/WallpaperGroups.qml").is_file()
        assert config.joinpath("shoji-shell/WallpaperGroupEditor.qml").is_file()
        assert json.loads(monitors.read_text()) == monitor_state, "Reinstall lost monitor settings"
        for name in ("Monitors.qml", "MonitorSettings.qml", "MonitorChoice.qml"):
            assert config.joinpath("shoji-shell", name).is_file()
        assert config.joinpath("shojiwm/src/monitors.ts").is_file()
        assert keyfile.read_text() == "synthetic-key-fixture\n", "Reinstall lost local DeepSeek key"
        assert keyfile.stat().st_mode & 0o777 == 0o600
        for name in ("Power.qml", "BatteryPanel.qml", "MusicSource.js", "DeepSeekWidget.qml", "deepseek-widget.py"):
            assert config.joinpath("shoji-shell", name).is_file()
        for name, value in local_profiles.items():
            assert json.loads(config.joinpath("shoji-shell", name).read_text()) == value, "Reinstall lost " + name
        assert activity.read_bytes() == b"synthetic private activity fixture"
        for name in ("NightLight.qml", "IdleSleep.qml", "Activity.qml", "WidgetEditor.qml", "CustomWidgetLayout.qml", "Switcher.qml"):
            assert config.joinpath("shoji-shell", name).is_file()
        manifests = list(home.glob(".local/state/tab-stack/backups/*/manifest.json"))
        assert len(manifests) == 2
        backed_up = [Path(e["backup"]) for m in manifests for e in json.loads(m.read_text()) if e["backup"]]
        assert any((p / "user-note").is_file() for p in backed_up)
        assert (home / ".local/bin/codex-resume-ghostty").stat().st_mode & 0o111
        print("Preview, isolated install, generated paths, runtime link, wallpaper groups, monitor/night/idle/widget profiles, private activity history and second-install backups: OK")


if __name__ == "__main__":
    main()
