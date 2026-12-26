pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

// The glass over the window overview. ShojiWM draws the windows themselves
// below this layer; here are only the hover frame, the title and the input:
// click a window to switch to it, click anywhere else or press Escape to close.
PanelWindow {
    id: root
    required property var output
    // Slots are in global logical pixels; this surface starts at the output origin.
    readonly property var slots: Overview.slots.filter(slot => slot.monitor === output.name)

    screen: output
    anchors { top: true; bottom: true; left: true; right: true }
    visible: Overview.open
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shoji-window-overview"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    surfaceFormat.opaque: false
    color: "transparent"
    onVisibleChanged: { if (visible) keys.forceActiveFocus(); }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Overview.close("")

        MouseArea {
            anchors.fill: parent
            onClicked: Overview.close("")
        }

        Repeater {
            model: root.slots
            Item {
                id: slot
                required property var modelData
                x: modelData.x - root.output.x
                y: modelData.y - root.output.y
                width: modelData.width
                height: modelData.height
                Accessible.role: Accessible.Button
                Accessible.name: modelData.title

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -4
                    visible: area.containsMouse
                    radius: 12
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.accent
                }
                Rectangle {
                    visible: area.containsMouse && slot.modelData.title !== ""
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.bottom
                    anchors.topMargin: 10
                    width: Math.min(title.implicitWidth, Math.max(slot.width, 160)) + 24
                    height: 26
                    radius: 13
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.92)
                    UiText {
                        id: title
                        anchors.centerIn: parent
                        width: parent.width - 24
                        horizontalAlignment: Text.AlignHCenter
                        text: slot.modelData.title
                        font.pixelSize: 12
                    }
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Overview.close(slot.modelData.windowId)
                }
            }
        }
    }
}
