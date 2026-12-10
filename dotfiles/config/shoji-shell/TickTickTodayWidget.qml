pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "TickTickGoals.js" as TickTickGoals

// Open TickTick tasks due today, without the inbox and «Другое».
Item {
    id: root
    implicitWidth: 340
    implicitHeight: content.implicitHeight + 40
    width: implicitWidth
    height: implicitHeight
    property var tasks: []
    property var projects: []
    property string error: ""
    readonly property var today: TickTickGoals.today(tasks, projects, clock.date.getTime())
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function open(task) {
        if (/^[0-9a-f]+$/.test(task.projectId) && /^[0-9a-f]+$/.test(task.id))
            Qt.openUrlExternally("https://ticktick.com/webapp/#p/" + task.projectId + "/tasks/" + task.id);
    }
    Process {
        id: collector
        running: true
        command: ["sh", decodeURIComponent(Qt.resolvedUrl("ticktick-today.sh").toString().replace("file://", ""))]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text);
                    if (!Array.isArray(value.projects) || !Array.isArray(value.tasks)) throw new Error("Not a list");
                    root.projects = value.projects;
                    root.tasks = value.tasks;
                    root.error = "";
                } catch (error) { root.error = "Не удалось прочитать ответ TickTick"; }
            }
        }
        onExited: exitCode => { if (exitCode !== 0) root.error = "Не удалось обновить TickTick"; }
    }
    Timer { interval: 300000; running: true; repeat: true; onTriggered: { if (!collector.running) collector.running = true; } }

    WidgetSurface { anchors.fill: parent }
    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            PanelIcon { implicitWidth: 16; implicitHeight: 16; name: "calendar-check"; tint: Theme.muted }
            UiText { Layout.fillWidth: true; text: "Сегодня"; font.pixelSize: 13; font.weight: Font.Medium }
            UiText {
                visible: root.today.length > 0
                text: root.today.length
                font.pixelSize: 10
                color: Theme.muted
            }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.10) }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: -6
            Layout.rightMargin: -6
            spacing: 2
            Repeater {
                model: root.today
                delegate: ToolButton {
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    id: row
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    hoverEnabled: true
                    Accessible.role: Accessible.Link
                    Accessible.name: modelData.title + " · " + modelData.project + (modelData.when ? " · " + modelData.when : "")
                    contentItem: RowLayout {
                        spacing: 10
                        // An empty ring like TickTick's checkbox, in the project's colour.
                        Rectangle {
                            implicitWidth: 14; implicitHeight: 14; radius: 7
                            color: "transparent"
                            border.width: 1.5
                            border.color: row.modelData.color || Theme.accent
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            UiText { Layout.fillWidth: true; text: row.modelData.title; font.pixelSize: 12 }
                            UiText { Layout.fillWidth: true; text: row.modelData.project; font.pixelSize: 10; color: Theme.muted }
                        }
                        UiText {
                            visible: !!row.modelData.when
                            text: row.modelData.when
                            font.pixelSize: 10; elide: Text.ElideNone
                            color: Theme.muted
                        }
                    }
                    background: Rectangle {
                        radius: 6
                        color: row.hovered ? Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.06) : "transparent"
                        border.width: row.visualFocus ? 1 : 0
                        border.color: Theme.muted
                    }
                    onClicked: root.open(modelData)
                }
            }
        }
        UiText {
            visible: !root.today.length || !!root.error
            Layout.fillWidth: true
            text: root.error || (collector.running ? "Получаю задачи…" : "На сегодня задач нет")
            font.pixelSize: 10; color: root.error ? Theme.danger : Theme.muted
        }
    }
}
