import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Adds a TickTick task to the inbox, due today as an all-day task.
Item {
    id: root
    implicitWidth: 286
    implicitHeight: content.implicitHeight + 32
    width: implicitWidth
    height: implicitHeight
    property string status: ""
    property bool failed: false

    function add() {
        const title = field.text.trim();
        if (!title || creator.running) return;
        creator.command = ["sh", "-c",
            // TickTick reads an all-day date in the given zone, so send local midnight with the system zone.
            'd=$(date -u -d "$(date +%F) 00:00 $(date +%z)" +%Y-%m-%dT%H:%M:%S+0000) && '
            + 'exec ticktick task create --project inbox --title "$1" --all-day --due-date "$d" '
            + '--time-zone "$(timedatectl show -p Timezone --value)" --json',
            "ticktick-add", title];
        creator.running = true;
        root.status = "Добавляю…";
        root.failed = false;
    }
    Process {
        id: creator
        onExited: exitCode => {
            root.failed = exitCode !== 0;
            root.status = root.failed ? "Не удалось добавить задачу" : "Добавлено во Входящие";
            if (!root.failed) field.clear();
        }
    }

    WidgetSurface { anchors.fill: parent }
    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 8
        UiText { text: "✅ Задача на сегодня"; font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true }
        SettingsField {
            id: field
            Layout.fillWidth: true
            placeholderText: "Входящие · Enter — добавить"
            enabled: !creator.running
            onAccepted: root.add()
        }
        UiText {
            visible: !!root.status
            Layout.fillWidth: true
            text: root.status
            font.pixelSize: 12; color: root.failed ? Theme.danger : Theme.muted
        }
    }
}
