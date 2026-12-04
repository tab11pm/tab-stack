import QtQuick

Rectangle {
    id: surface
    property real grainAlpha: 0.045
    radius: 10
    color: Qt.darker(Theme.surface, 1.12)
    border.width: 1
    border.color: Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, 0.10)
    // The limits widget's fine, stationary grain. A texture pattern painted nothing here, so the dots are drawn directly.
    Canvas {
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        readonly property real strength: surface.grainAlpha
        onStrengthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.clearRect(0, 0, width, height);
            if (width < 2 || height < 2) return;
            ctx.beginPath();
            ctx.roundedRect(1, 1, width - 2, height - 2, surface.radius - 1, surface.radius - 1);
            ctx.clip();
            ctx.fillStyle = "white";
            ctx.globalAlpha = strength;
            let seed = 173;
            for (let i = 0; i < Math.floor(width * height / 3); i++) {
                seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
                const x = Math.floor(seed / 4294967296 * width);
                seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
                const y = Math.floor(seed / 4294967296 * height);
                ctx.fillRect(x, y, 1, 1);
            }
        }
    }
}
