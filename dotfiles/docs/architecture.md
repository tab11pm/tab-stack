# Desktop architecture

```mermaid
flowchart TD
  Login[Wayland login session] --> WM[ShojiWM fork / native Rust compositor]
  WM --> TS[TSX config and window manager]
  TS --> FX[Window / layout / monitor GPU effects]
  TS --> Shell[Quickshell QML shell]
  TS --> Launcher[Patched Walker + Elephant]
  Shell --> Protocols[Wayland toplevels / workspaces / layers]
  Shell --> IPC[Local ShojiWM IPC]
  Shell --> Local[PipeWire / MPRIS / NetworkManager / BlueZ]
  Shell --> Gate[Explicit integration flags]
  Gate --> CLI[Installing user's CLI adapters]
```

## Compositor layer

`config/shojiwm/src/index.tsx` is the composition entrypoint. It configures outputs,
input, environment, processes and hotkeys; assigns window, layer and popup effects;
builds CSD/SSD window paths; and serves local IPC. `window-manager.ts` owns window
geometry, tiling/floating layout, focus, workspace state, fullscreen, minimization,
dragging and transitions. `window-animation.ts` provides animation helpers.

Runtime IPC is newline-delimited JSON over
`${XDG_RUNTIME_DIR}/shojiwm-${WAYLAND_DISPLAY}.sock`. Methods and handlers are in
`index.tsx` (`workspaces.get`, workspace/window activation, `dock.get`). The shell's
workspace strip uses `Quickshell.WindowManager`; its dock also asks custom IPC
about occlusion/fullscreen and pointer proximity. Replacing that socket with a
foreign compositor API is not a configuration-only change.

`src/monitors.ts` registers `monitors.get`, `restore`, `apply-layout`, `preview`,
`confirm` and `cancel` methods (each with the `monitors.` prefix), plus
`monitors.changed` broadcasts. It owns mode validation and the 15-second rollback
in the compositor. `Monitors.qml` owns drafts and atomic local profile writes;
`MonitorSettings.qml` and `MonitorChoice.qml` expose the controls in the system
panel. `WidgetLayouts.qml` uses the selected primary output for panel/dock/widgets.

The keyboard indicator reads the fork's per-session layout-status JSON file in
`XDG_RUNTIME_DIR`. The native workspace transition API is another fork dependency.
See [fork provenance](fork.md) before substituting upstream binaries.

## Shell layer

`shell.qml` creates wallpaper surfaces for all outputs and controls on the chosen
primary output. `ScreenShell.qml` builds the top panel, tray, popups and dock UI.
`Dock.qml` groups toplevels and owns pin state. `Services.qml`, `Media.qml`,
`Keyboard.qml` and `Notifications.qml` expose local system state; `ControlCentre.qml`
and its children invoke explicit local controls. `Power.qml` exposes UPower and
supported power profiles; `BatteryPanel.qml` is opened from the battery button.
`MusicSource.js` selects browser and Telegram MPRIS players and `MusicWidget.qml` exposes
capability-gated transport/seek controls. The wallpaper input region includes
those controls and keeps them disabled during transitions.

`deepseek-widget.py` polls opt-in API balance and maintains a private local
estimate ledger shared by `HomeAccounts.qml` and `DeepSeekWidget.qml`.
`session-resume.py` reads Codex/OpenCode databases without modifying them;
widget archiving uses its own separate local index.

The wallpaper pipeline is `Wallpapers.qml` (library/state) → `WallpaperPicker.qml`
(choice and previews) → `WallpaperTransition.qml` (two images and progress).
`WidgetLayouts.qml` defines sets/positions and registers transitions per output.
`WidgetWaveLoader.qml` creates eligible widgets; `WidgetWaveSnapshot.qml` preserves
their old positions during relocation; `WidgetWaveMask.qml` reveals/hides them.
`HermesHud.qml` participates in that transition while using its own layer windows
and opening the conversation above or below its strip according to placement.

Collectors emit JSON to QML `Process` objects. Public account gates live in
`Settings.qml`, collector entrypoints and the Hermes send path. Do not replace
disabled integrations with real data fixtures. The public tree contains no
wallpaper selections, dock pin state or account caches from the author's machine.

## Launcher and application layer

Elephant provides search data. Walker renders it and launches selected actions.
`patches/walker/shoji.patch` adds the favorites, clock/footer, result tags and icon
handling required by `config/walker/themes/shoji/layout.xml`. The native icon loader
handles application logos; Lucide is used for service/navigation controls.

Ghostty is the terminal target for launcher commands and the optional Codex session
chooser. The desktop session widget copies resume commands to the clipboard. System
applications, browser profiles, network credentials, model/provider settings and
GPU Screen Recorder preferences are outside the distribution.

The [October 12 source update](update-2026-10-12.md) adds local activity accounting,
night-filter IPC, idle lock/suspend control, MRU switching and a persisted widget
library. Library snapshots retain outgoing widget placements during transitions.
The optional [session wrapper](session.md) owns its compositor and a scoped
systemd target while the compositor continues to supervise shell and polkit.
