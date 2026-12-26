pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "GithubTime.js" as GithubTime

// Three repositories the gh account pushed to most recently.
Item {
    id: root
    implicitWidth: 286
    implicitHeight: content.implicitHeight + 40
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
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            PanelIcon { implicitWidth: 16; implicitHeight: 16; name: "folder-git-2"; tint: Theme.muted }
            UiText { Layout.fillWidth: true; text: "Последние проекты"; font.pixelSize: 13; font.weight: Font.Medium }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.10) }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: -6
            Layout.rightMargin: -6
            spacing: 2
            Repeater {
                model: root.repos
                delegate: ToolButton {
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    id: repoRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 44
                    hoverEnabled: true
                    Accessible.role: Accessible.Link
                    Accessible.name: modelData.name + ", " + GithubTime.ago(modelData.pushedAt, clock.date.getTime())
                    contentItem: ColumnLayout {
                        spacing: 2
                        UiText {
                            Layout.fillWidth: true
                            text: repoRow.modelData.name
                            font.pixelSize: 12; font.weight: Font.Medium
                            elide: Text.ElideMiddle
                        }
                        UiText {
                            Layout.fillWidth: true
                            text: [repoRow.modelData.private ? "приватный" : "", repoRow.modelData.language || "",
                                GithubTime.ago(repoRow.modelData.pushedAt, clock.date.getTime())].filter(Boolean).join(" · ")
                            font.pixelSize: 10; color: Theme.muted
                        }
                    }
                    background: Rectangle {
                        radius: 6
                        color: repoRow.hovered ? Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.06) : "transparent"
                        border.width: repoRow.visualFocus ? 1 : 0
                        border.color: Theme.muted
                    }
                    onClicked: root.open(modelData.url)
                }
            }
        }
        UiText {
            visible: !root.repos.length || !!root.error
            Layout.fillWidth: true
            text: root.error || (collector.running ? "Получаю проекты…" : "Пока нет проектов")
            font.pixelSize: 10; color: root.error ? Theme.danger : Theme.muted
        }
    }
}
