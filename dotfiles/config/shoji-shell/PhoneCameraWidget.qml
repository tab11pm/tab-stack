import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Shows the phone camera in a scrcpy window and records it to ~/Videos.
Item {
    id: root
    implicitWidth: 286
    implicitHeight: content.implicitHeight + 40
    width: implicitWidth
    height: implicitHeight
    property string facing: "back"
    property bool portrait: true
    property bool recording: false
    property bool restartRecording: false
    property string file: ""
    property string status: ""
    property bool failed: false
    readonly property string videos: Quickshell.env("HOME") + "/Videos"

    function launch(record) {
        root.recording = record;
        root.file = record ? root.videos + "/phone-camera-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".mp4" : "";
        camera.command = ["sh", "-c", 'mkdir -p "$1" && shift && exec scrcpy "$@"', "phone-camera", root.videos,
            "--video-source=camera", "--camera-facing=" + root.facing, "--camera-ar=16:9", "--max-size=1920",
            "--window-title=Камера телефона",
            // shortcut: sensor angles of this phone (back 90°, front 270°, usual for Android); read them from `dumpsys media.camera` if another phone comes out sideways.
            "--capture-orientation=" + (!root.portrait ? 0 : root.facing === "back" ? 90 : 270)]
            // Mirror only the preview of the front camera; the recording stays as others see you.
            .concat(root.facing === "front" ? ["--display-orientation=flip0"] : [])
            .concat(record ? ["--no-audio-playback", "--record=" + root.file] : ["--no-audio"]);
        camera.running = true;
        root.failed = false;
        root.status = record ? "Идёт запись…" : "Камера включена";
    }
    function toggleRecording() {
        if (!camera.running) root.launch(true);
        else if (root.recording) camera.running = false;
        else { root.restartRecording = true; camera.running = false; }
    }
    function explain(log) {
        if (log.includes("unauthorized")) return "Подтвердите отладку по USB на телефоне";
        if (log.includes("Could not find any ADB device")) return "Телефон не найден: подключите по USB";
        if (log.includes("Android 12")) return "Нужен Android 12 или новее";
        const line = log.split("\n").find(l => l.startsWith("ERROR:"));
        return line ? line.slice(7) : "scrcpy завершился с ошибкой";
    }
    Process {
        id: camera
        stderr: StdioCollector { id: log; waitForEnd: false }
        onExited: exitCode => {
            if (root.restartRecording) {
                root.restartRecording = false;
                root.launch(true);
                return;
            }
            root.failed = exitCode !== 0;
            root.status = root.failed ? root.explain(log.text)
                : root.recording ? "Сохранено: ~/Videos/" + root.file.split("/").pop() : "";
            root.recording = false;
        }
    }

    WidgetSurface { anchors.fill: parent }
    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 10
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            PanelIcon { implicitWidth: 16; implicitHeight: 16; name: "camera"; tint: Theme.muted }
            UiText { Layout.fillWidth: true; text: "Камера телефона"; font.pixelSize: 13; font.weight: Font.Medium }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ActionButton {
                Layout.fillWidth: true
                translucent: true
                text: camera.running && !root.recording ? "Выключить" : "Показать"
                enabled: !root.recording
                onClicked: camera.running ? camera.running = false : root.launch(false)
            }
            ActionButton {
                Layout.fillWidth: true
                translucent: true
                highlighted: root.recording
                text: root.recording ? "Стоп" : "Запись"
                onClicked: root.toggleRecording()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ActionButton {
                Layout.fillWidth: true
                translucent: true
                text: root.facing === "back" ? "Основная" : "Фронтальная"
                hint: "Переключить камеру"
                enabled: !camera.running
                onClicked: root.facing = root.facing === "back" ? "front" : "back"
            }
            ActionButton {
                Layout.fillWidth: true
                translucent: true
                text: root.portrait ? "Вертикально" : "Горизонтально"
                hint: "Как стоит телефон"
                enabled: !camera.running
                onClicked: root.portrait = !root.portrait
            }
        }
        UiText {
            visible: !!root.status
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: root.status
            font.pixelSize: 10; color: root.failed ? Theme.danger : Theme.muted
        }
    }
}
