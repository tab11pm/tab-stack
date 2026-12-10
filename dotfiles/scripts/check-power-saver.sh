#!/usr/bin/env bash
# Drives the low-battery logic of Power.qml against a fake powerprofilesctl:
# Persistent alerts repeat 5 points below acknowledgement; charger restores the
# previous profile and a hand-picked profile is kept.
set -euo pipefail
S="${SHELL_DIR:-$(cd "$(dirname "$0")/../config/shoji-shell" && pwd)}"
Q="${QUICKSHELL:-$HOME/.local/share/shoji-shell/quickshell/bin/quickshell}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/run"; chmod 700 "$T/run"
echo performance > "$T/profile"
cat > "$T/bin/powerprofilesctl" <<EOF
#!/bin/sh
[ "\$1" = set ] && { echo "\$2" > "$T/profile"; exit 0; }
for p in performance balanced power-saver; do
    [ "\$p" = "\$(cat "$T/profile")" ] && echo "* \$p:" || echo "  \$p:"
done
EOF
chmod +x "$T/bin/powerprofilesctl"
# Replace the UPower inputs; keep the real threshold and alert handlers.
sed -e 's/readonly property bool present: .*/property bool present: true/' \
    -e 's/readonly property int percentage: .*/property int percentage: 12/' \
    -e '/readonly property bool low:/s/UPower.onBattery/testOnBattery/' \
    -e '/id: power/a\    property bool testOnBattery: true' "$S/Power.qml" > "$T/Power.qml"
grep -q 'property int percentage: 12' "$T/Power.qml"
echo 'singleton Power 1.0 Power.qml' > "$T/qmldir"
cat > "$T/shell.qml" <<'EOF'
import QtQuick
import Quickshell

ShellRoot {
    id: root
    property int step: 0
    Component.onCompleted: {
        if (!Power.alert) { fail("no alert when shell starts below threshold"); return; }
        Power.percentage = 80;
    }
    function fail(why) { console.error("FAIL step " + step + ": " + why); Qt.quit(); }
    Timer { interval: 18000; running: true; onTriggered: root.fail("timeout, profile=" + Power.activeProfile) }
    Timer {
        interval: 50; running: true; repeat: true
        onTriggered: {
            if (Power.busy) return;
            const p = Power.activeProfile;
            if (root.step === 0 && p === "performance") { Power.percentage = 15; Power.testOnBattery = true; root.step = 1; }
            else if (root.step === 1 && p === "power-saver") {
                if (!Power.alert || Power.restoreProfile !== "performance") { root.fail("no alert or nothing to restore"); return; }
                root.step = 10; persistent.start();
            } else if (root.step === 2 && p === "performance") {
                if (Power.alert) root.fail("alert survived the charger");
                Power.percentage = 15; Power.testOnBattery = true; root.step = 3;
            } else if (root.step === 3 && p === "power-saver") { Power.setProfile("balanced"); root.step = 4; }
            else if (root.step === 4 && p === "balanced") {
                if (!Power.alert) { root.fail("new discharge cycle did not alert"); return; }
                Power.testOnBattery = false;
                if (Power.alert) { root.fail("charger did not close visible alert"); return; }
                root.step = 5; settle.start();
            }
        }
    }
    Timer {
        id: persistent; interval: 11000
        onTriggered: {
            if (!Power.alert) { root.fail("alert expired without confirmation"); return; }
            Power.percentage = 13;
            Power.acknowledgeAlert();
            if (Power.alert) { root.fail("confirmation did not close alert"); return; }
            Power.percentage = 9;
            if (Power.alert) { root.fail("repeated before a 5 point drop from confirmation"); return; }
            Power.percentage = 8;
            if (!Power.alert) { root.fail("no repeat after 5 point drop"); return; }
            Power.acknowledgeAlert();
            Power.percentage = 4;
            if (Power.alert) { root.fail("repeated before second 5 point drop"); return; }
            Power.percentage = 2;
            if (!Power.alert) { root.fail("skipped battery update missed repeat"); return; }
            Power.acknowledgeAlert();
            Power.percentage = 3;
            Power.percentage = 2;
            if (Power.alert) { root.fail("battery jitter repeated alert"); return; }
            Power.testOnBattery = false;
            Power.percentage = 15;
            root.step = 2;
        }
    }
    Timer {
        id: settle; interval: 600
        onTriggered: {
            if (Power.activeProfile !== "balanced") root.fail("hand-picked profile was overridden");
            else { console.log("PASS power-saver"); Qt.quit(); }
        }
    }
}
EOF
out="$(PATH="$T/bin:$PATH" XDG_RUNTIME_DIR="$T/run" QT_QPA_PLATFORM=offscreen timeout 25 "$Q" --no-duplicate --path "$T/shell.qml" 2>&1 || true)"
if grep -q "PASS power-saver" <<<"$out" && [ "$(cat "$T/profile")" = balanced ]; then
    echo "PASS power-saver"
else
    echo "$out" | tail -20; exit 1
fi
