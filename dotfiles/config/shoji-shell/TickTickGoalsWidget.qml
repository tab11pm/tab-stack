pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "TickTickGoals.js" as TickTickGoals

// Open TickTick tasks tagged «📈цели» from every project for the coming month, one lane per project.
Item {
    id: root
    implicitWidth: 760
    implicitHeight: content.implicitHeight + 40
    width: implicitWidth
    height: implicitHeight
    property var tasks: []
    property var projects: []
    property string error: ""
    readonly property var timeline: TickTickGoals.timeline(tasks, projects, clock.date.getTime())
    SystemClock { id: clock; precision: SystemClock.Hours }

    function position(ms, width) {
        return (ms - timeline.from) / (timeline.to - timeline.from) * width;
    }
    function open(goal) {
        if (/^[0-9a-f]+$/.test(goal.projectId) && /^[0-9a-f]+$/.test(goal.id))
            Qt.openUrlExternally("https://ticktick.com/webapp/#p/" + goal.projectId + "/tasks/" + goal.id);
    }
    Process {
        id: collector
        running: true
        command: ["sh", decodeURIComponent(Qt.resolvedUrl("ticktick-goals.sh").toString().replace("file://", ""))]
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
            PanelIcon { implicitWidth: 16; implicitHeight: 16; name: "target"; tint: Theme.muted }
            UiText { Layout.fillWidth: true; text: "Цели"; font.pixelSize: 13; font.weight: Font.Medium }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.10) }
        Item {
            id: chart
            Layout.fillWidth: true
            visible: root.timeline.lanes.length > 0
            implicitHeight: lanes.y + lanes.implicitHeight
            readonly property real labelWidth: 120
            readonly property real trackWidth: width - labelWidth

            Repeater {
                model: root.timeline.days
                delegate: Item {
                    id: dayColumn
                    required property var modelData
                    x: chart.labelWidth + root.position(modelData.start, chart.trackWidth)
                    width: chart.trackWidth / root.timeline.days.length
                    height: chart.height
                    Rectangle {
                        y: lanes.y; width: parent.width; height: parent.height - y
                        color: Theme.raised; opacity: 0.35; visible: dayColumn.modelData.weekend
                    }
                    UiText { text: dayColumn.modelData.month; font.pixelSize: 10; color: Theme.muted; elide: Text.ElideNone }
                    UiText {
                        y: 16; width: parent.width
                        horizontalAlignment: Text.AlignHCenter; elide: Text.ElideNone
                        text: dayColumn.modelData.number
                        font.pixelSize: 10
                        font.weight: dayColumn.modelData.today ? Font.DemiBold : Font.Normal
                        color: dayColumn.modelData.today ? Theme.danger : Theme.muted
                    }
                }
            }
            Rectangle {
                x: chart.labelWidth + root.position(clock.date.getTime(), chart.trackWidth)
                y: lanes.y; width: 1; height: chart.height - y
                color: Theme.danger; opacity: 0.8
            }
            Column {
                id: lanes
                y: 36
                width: chart.width
                Repeater {
                    model: root.timeline.lanes
                    delegate: Item {
                        id: lane
                        required property var modelData
                        width: lanes.width
                        height: 12 + modelData.goals.length * 26
                        Rectangle { width: parent.width; height: 1; color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.10) }
                        UiText {
                            x: 4; y: 8; width: chart.labelWidth - 12
                            text: lane.modelData.name
                            font.pixelSize: 11
                        }
                        Repeater {
                            model: lane.modelData.goals
                            delegate: Item {
                                id: chip
                                required property var modelData
                                required property int index
                                readonly property bool dated: isFinite(modelData.start)
                                readonly property real start: chart.labelWidth + (dated ? root.position(modelData.start, chart.trackWidth) : 0)
                                readonly property real end: dated ? chart.labelWidth + root.position(modelData.end, chart.trackWidth) : start + 6
                                // The block marks the exact dates; the title sits beside it, left of it near the right edge.
                                readonly property bool titleLeft: end + 6 + title.implicitWidth > chart.width
                                y: 6 + index * 26
                                x: titleLeft ? Math.max(chart.labelWidth, start - 6 - title.implicitWidth) : start
                                width: titleLeft ? end - x : end - start + 6 + title.implicitWidth
                                height: 22
                                Accessible.role: Accessible.Link
                                Accessible.name: chip.modelData.title
                                Accessible.onPressAction: root.open(chip.modelData)
                                Rectangle {
                                    x: chip.start - chip.x; width: Math.max(4, chip.end - chip.start); height: parent.height
                                    radius: 3
                                    // Undated goals get an outline: they have no place on the timeline.
                                    color: chip.dated ? chip.modelData.color || Theme.accent : "transparent"
                                    border.width: chip.dated ? 0 : 1
                                    border.color: chip.modelData.color || Theme.accent
                                    opacity: chipHover.hovered ? 1 : 0.85
                                }
                                UiText {
                                    id: title
                                    x: chip.titleLeft ? 0 : chip.end - chip.x + 6
                                    width: chip.titleLeft ? chip.start - chip.x - 6 : implicitWidth
                                    horizontalAlignment: chip.titleLeft ? Text.AlignRight : Text.AlignLeft
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: chip.modelData.title + (chip.dated ? "" : " · без даты")
                                    font.pixelSize: 11
                                    color: chipHover.hovered ? Theme.ink : Theme.muted
                                }
                                HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: root.open(chip.modelData) }
                            }
                        }
                    }
                }
            }
        }
        UiText {
            visible: !root.timeline.lanes.length || !!root.error
            Layout.fillWidth: true
            text: root.error || (collector.running ? "Получаю цели…" : "Нет целей на ближайший месяц")
            font.pixelSize: 10; color: root.error ? Theme.danger : Theme.muted
        }
    }
}
