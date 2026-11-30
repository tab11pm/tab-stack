pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "GithubTime.js" as GithubTime

// Three repositories the gh account pushed to most recently.
Item {
    id: root
    implicitWidth: 286
    implicitHeight: content.implicitHeight + 32
    width: implicitWidth
    height: implicitHeight
    property var repos: []
    property string error: ""
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function open(url) {
        if (typeof url === "string" && url.startsWith("https://github.com/")) Qt.openUrlExternally(url);
    }
    Process {
        id: collector
        running: true
        command: ["gh", "api", "--hostname", "github.com",
            "user/repos?sort=pushed&per_page=3&affiliation=owner,collaborator,organization_member",
            "--jq", "[.[] | {name: .full_name, url: .html_url, language, pushedAt: .pushed_at, private}]"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const value = JSON.parse(text);
                    if (!Array.isArray(value)) throw new Error("Not a list");
                    root.repos = value;
                    root.error = "";
                } catch (error) { root.error = "Не удалось прочитать ответ GitHub"; }
            }
        }
        onExited: exitCode => { if (exitCode !== 0) root.error = "Не удалось обновить GitHub"; }
    }
    Timer { interval: 300000; running: true; repeat: true; onTriggered: { if (!collector.running) collector.running = true; } }

    WidgetSurface { anchors.fill: parent }
    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 12
        UiText { text: "Последние проекты"; font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true }
        Repeater {
            model: root.repos
            delegate: Item {
                id: repoRow
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: rowContent.implicitHeight + 4
                Accessible.role: Accessible.Link
                Accessible.name: modelData.name + ", " + GithubTime.ago(modelData.pushedAt, clock.date.getTime())
                Accessible.onPressAction: root.open(repoRow.modelData.url)
                Rectangle {
                    anchors.fill: parent; anchors.margins: -4
                    radius: 4; color: Theme.raised; visible: rowHover.hovered
                }
                ColumnLayout {
                    id: rowContent
                    width: parent.width
                    spacing: 3
                    UiText {
                        Layout.fillWidth: true
                        text: repoRow.modelData.name
                        font.pixelSize: 12; font.weight: Font.DemiBold
                        elide: Text.ElideMiddle
                    }
                    UiText {
                        Layout.fillWidth: true
                        text: [repoRow.modelData.private ? "приватный" : "", repoRow.modelData.language || "",
                            GithubTime.ago(repoRow.modelData.pushedAt, clock.date.getTime())].filter(Boolean).join(" · ")
                        font.pixelSize: 10; color: Theme.muted
                    }
                }
                HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.open(repoRow.modelData.url) }
            }
        }
        UiText {
            visible: !root.repos.length || !!root.error
            Layout.fillWidth: true
            text: root.error || (collector.running ? "Получаю проекты…" : "Пока нет проектов")
            font.pixelSize: 12; color: root.error ? Theme.danger : Theme.muted
        }
    }
}
