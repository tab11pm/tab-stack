pragma ComponentBehavior: Bound
import QtQuick
import "WidgetLayoutState.js" as LayoutState

// The tabs of one widget group. Its members share a place; only the chosen one is loaded.
WidgetSurface {
    id: root
    required property var output
    required property var transition
    // An entry of WidgetLayouts.groupsOn(), or null for a spare strip.
    property var group: null
    readonly property var members: group ? group.members : []
    readonly property var placement: group ? group.placement : WidgetLayouts.hiddenPlacement
    property real wheel: 0

    function limit(value, most) { return Math.max(0, Math.min(Math.max(0, most), value)); }
    function choose(id) { if (group) WidgetLayouts.activate(id, group.layout); }
    function step(by) {
        const index = members.indexOf(group.active);
        choose(members[(index + by + members.length) % members.length]);
    }

    visible: !!group && !transition.preparing && !transition.transitioning && !LiveWallpapers.busy
    width: visible ? row.implicitWidth + 8 : 0
    height: visible ? WidgetLayouts.tabsReserve - 6 : 0
    // The strip stands at the group's own place; WidgetLayouts.placement() moves the members clear of it.
    x: limit(WidgetLayouts.horizontalPosition(placement, output.width, width), output.width - width)
    y: limit(WidgetLayouts.verticalPosition(placement, output.height, height), output.height - height)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: root.members
            delegate: Item {
                id: tab
                required property string modelData
                readonly property bool selected: !!root.group && root.group.active === modelData
                readonly property string label: (LayoutState.catalog.find(item => item.id === modelData) || {}).label || modelData
                implicitWidth: caption.implicitWidth + 16
                implicitHeight: 22
                Accessible.role: Accessible.Button
                Accessible.name: label
                Accessible.checkable: true
                Accessible.checked: selected
                Accessible.onPressAction: root.choose(tab.modelData)
                Rectangle {
                    anchors.fill: parent; radius: 6
                    color: Theme.raised
                    visible: tab.selected || tabHover.hovered
                }
                UiText {
                    id: caption
                    anchors.centerIn: parent
                    text: tab.label
                    font.pixelSize: 11
                    color: tab.selected ? Theme.accent : Theme.muted
                }
                HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.choose(tab.modelData) }
            }
        }
    }
    WheelHandler {
        // A touchpad sends many small deltas; one notch of a mouse wheel is 120.
        onWheel: event => {
            root.wheel += event.angleDelta.y || event.angleDelta.x;
            if (Math.abs(root.wheel) < 120 || !root.group) return;
            root.step(root.wheel < 0 ? 1 : -1);
            root.wheel = 0;
        }
    }
}
