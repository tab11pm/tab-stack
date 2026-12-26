//@ pragma UseQApplication
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QSG_RENDER_LOOP=threaded
//@ pragma Env QT_WAYLAND_USE_DATA_CONTROL=1
//@ pragma IconTheme Shoji
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    // Instantiate the scheduler even when the system panel has never been opened.
    readonly property bool nightLightReady: NightLight.loaded
    // Monitor inactivity even when the control centre is closed.
    readonly property bool idleSleepReady: IdleSleep.loaded
    readonly property bool cursorFxReady: CursorFx.loaded
    readonly property bool activityReady: Activity.loaded
    IpcHandler {
        target: "activity"
        function toggle(): void { Activity.toggle(); }
        function setLocked(value: bool): void { Activity.setLocked(value); }
        function status(): string { return JSON.stringify({ ready: Activity.loaded, manualPaused: Activity.manualPaused, tracking: Activity.tracking, status: Activity.status, error: Activity.error }); }
    }
    property string primaryOutputName: WidgetLayouts.primaryOutputName
    readonly property var primaryOutput: Quickshell.screens.find(screen => screen.name === primaryOutputName)
        || Quickshell.screens[0] || null
    property string panelScreen: ""
    property string panelPage: ""
    // shortcut: kept in memory only, a shell restart falls back to the first preset.
    property string layoutBeforeHide: ""
    property string shortcutsOutput: ""
    property bool shortcutManagerOpen: false
    property bool panelReady: false
    property var desktopMusic: null
    Binding {
        target: Media
        property: "active"
        value: (root.panelPage === "controls" && root.panelReady)
            || (SystemSettings.opened && SystemSettings.page === "audio")
    }
    SystemSettingsDrawer {}
    Connections {
        target: SystemSettings
        function onOpenedChanged(): void { if (SystemSettings.opened) root.panelPage = ""; }
    }
    property var stats: ({})
    property double statsAt: 0
    property bool statsReady: false
    property var game: ({})
    property double gameAt: 0
    readonly property bool processStatsWanted: Wallpapers.ready && WidgetLayouts.onDesktop("gaming-home")
    onProcessStatsWantedChanged: {
        if (statsReady && statsProcess && statsProcess.running)
            statsProcess.write(JSON.stringify({ processes: processStatsWanted }) + "\n");
    }
    IpcHandler {
        target: "session"
        function lock(): void { LockScreen.request(); }
    }
    function toggleShortcutWindow(outputName, manager) {
        if (WidgetEditor.targetOutput !== "" && WidgetEditor.busy) return;
        if (!Quickshell.screens.some(screen => screen.name === outputName)) return;
        if (root.shortcutsOutput === outputName && root.shortcutManagerOpen === manager) {
            root.shortcutsOutput = "";
            return;
        }
        Wallpapers.cancel();
        ScreenShaders.cancel();
        root.panelPage = "";
        WidgetEditor.cancel();
        root.shortcutManagerOpen = manager;
        root.shortcutsOutput = outputName;
    }
    IpcHandler {
        target: "shortcuts"
        function toggle(outputName: string): void { root.toggleShortcutWindow(outputName, false); }
        function close(): void { root.shortcutsOutput = ""; }
    }
    IpcHandler {
        target: "shortcut-manager"
        function toggle(outputName: string): void { root.toggleShortcutWindow(outputName, true); }
        function close(): void { root.shortcutsOutput = ""; }
    }
    IpcHandler {
        target: "wallpaper"
        function toggle(outputName: string): void { Wallpapers.toggle(outputName); }
        function open(): void {
            if (Wallpapers.targetOutput !== "") return;
            const screen = root.primaryOutput;
            if (screen) Wallpapers.toggle(screen.name);
        }
        function cancel(): void { Wallpapers.cancel(); }
        function status(): string {
            return JSON.stringify({ ready: Wallpapers.ready, saving: Wallpapers.saving,
                busy: LiveWallpapers.busy, active: LiveWallpapers.active,
                pickerRequested: Wallpapers.targetOutput !== "", error: Wallpapers.error,
                targetOutput: Wallpapers.targetOutput, primaryOutput: root.primaryOutputName,
                suspendedLive: Wallpapers.liveLayers().length
                    - (Wallpapers.renderableLive(Wallpapers.document) || { layers: [] }).layers.length,
                outputs: Quickshell.screens.map(screen => screen.name) });
        }
    }
    IpcHandler {
        target: "widgets"
        function toggle(outputName: string): void { WidgetEditor.toggle(outputName); }
        function cancel(): void { WidgetEditor.cancel(); }
        // Step through presets after "empty"; "empty" is reached only via hideToggle.
        function cycle(step: int): void {
            const ids = WidgetLayouts.layouts.map(value => value.id).filter(id => id !== "empty");
            if (!ids.length) return;
            const index = ids.indexOf(Wallpapers.layoutId);
            const next = index < 0 ? (step > 0 ? 0 : ids.length - 1) : (index + step + ids.length) % ids.length;
            Wallpapers.activateLayout(ids[next]);
        }
        function hideToggle(): void {
            if (Wallpapers.layoutId !== "empty") {
                root.layoutBeforeHide = Wallpapers.layoutId;
                Wallpapers.activateLayout("empty");
            } else if (!Wallpapers.activateLayout(root.layoutBeforeHide)) {
                cycle(1);
            }
        }
        function status(): string {
            return JSON.stringify({ ready: CustomWidgetLayout.ready, busy: WidgetEditor.busy,
                targetOutput: WidgetEditor.targetOutput, layouts: WidgetLayouts.layouts.length,
                primary: WidgetLayouts.primaryOutputName,
                secondary: WidgetLayouts.secondaryOutput ? WidgetLayouts.secondaryOutput.name : "",
                visibleWidgets: Object.keys(WidgetLayouts.current.widgets || {})
                    .filter(id => WidgetLayouts.onDesktop(id)),
                error: CustomWidgetLayout.error });
        }
    }
    Connections {
        target: WidgetEditor
        function onTargetOutputChanged(): void {
            if (WidgetEditor.targetOutput !== "") { root.panelPage = ""; root.shortcutsOutput = ""; }
        }
    }
    Connections {
        target: Wallpapers
        function onTargetOutputChanged(): void {
            if (Wallpapers.targetOutput !== "") { root.panelPage = ""; root.shortcutsOutput = ""; }
        }
    }
    Connections {
        target: ScreenShaders
        function onTargetOutputChanged(): void {
            if (ScreenShaders.targetOutput !== "") { root.panelPage = ""; root.shortcutsOutput = ""; }
        }
    }
    function toggle(screenName, page) {
        root.shortcutsOutput = "";
        if (WidgetEditor.targetOutput !== "" && WidgetEditor.busy) return;
        WidgetEditor.cancel();
        if (panelScreen === screenName && panelPage === page) {
            panelPage = "";
        } else {
            panelScreen = screenName;
            panelPage = page;
            Notifications.toast = null;
        }
    }
    Process {
        running: Wallpapers.ready && WidgetLayouts.onDesktop("gaming-home")
        command: ["python3", Qt.resolvedUrl("game-fps").toString().replace("file://", ""), "--watch"]
        onRunningChanged: { if (!running) { root.game = ({}); root.gameAt = 0; } }
        stdout: SplitParser {
            onRead: data => {
                try { root.game = JSON.parse(data); root.gameAt = Date.now(); }
                catch (error) { console.warn("Game telemetry:", error); }
            }
        }
    }
    Process {
        id: statsProcess
        stdinEnabled: true
        onRunningChanged: { if (!running) root.statsReady = false; }
        running: (root.panelPage === "controls" && root.panelReady)
            || (Wallpapers.ready && (WidgetLayouts.onDesktop("home") && Settings.enabled("home")))
            || (Wallpapers.ready && WidgetLayouts.onDesktop("gaming-home"))
        command: ["python3", Qt.resolvedUrl("system-stats.py").toString().replace("file://", "")]
        stdout: SplitParser {
            onRead: data => {
                try {
                    root.stats = JSON.parse(data); root.statsAt = Date.now();
                    if (root.stats.telemetryReady) {
                        root.statsReady = true;
                        statsProcess.write(JSON.stringify({ processes: root.processStatsWanted }) + "\n");
                    }
                }
                catch (error) { console.warn("System telemetry:", error); }
            }
        }
    }
    // Backgrounds belong to every output; desktop controls stay on the primary.
    Variants {
        model: Quickshell.screens
        WallpaperScreen {
            required property var modelData
            output: modelData
            shell: root
        }
    }
    Variants {
        model: Quickshell.screens
        WidgetEditorScreen {
            required property var modelData
            output: modelData
        }
    }
    ScreenshotPicker {}
    HermesHud {
        output: WidgetLayouts.outputFor("hermes") || root.primaryOutput
        layoutEnabled: Wallpapers.ready && WidgetLayouts.enabledOn("hermes", output)
        placement: WidgetLayouts.placement("hermes")
    }
    Variants {
        model: root.primaryOutput ? [root.primaryOutput] : []
        ScreenShell {
            required property var modelData
            output: modelData
            shell: root
        }
    }
    Variants {
        model: Quickshell.screens
        SnowLayer {
            required property var modelData
            output: modelData
        }
    }
    Variants {
        model: Quickshell.screens
        WindowOverview {
            required property var modelData
            output: modelData
        }
    }
}
