# Configure the desktop

Edit the **installed copy** under `$XDG_CONFIG_HOME` (default `~/.config`). The
repository is the publication source, not a live config symlink. Keep personal
integration settings outside the checkout.

## Keys and window management

Bindings live in `shojiwm/src/index.tsx`; behavior lives in `src/window-manager.ts`.

| Key | Action |
| --- | --- |
| `Super+Return` | Ghostty |
| `Super+Space` | Walker |
| `Super+V` | Clipboard history: `Enter` copies, `Ctrl+P` pins, `Ctrl+D` deletes, `Ctrl+Shift+D` clears all but pinned |
| `Super+A` | Toggle window overview (same as four fingers up) |
| `Super+K` | Searchable keyboard shortcuts list |
| `Super+Shift+K` | Keyboard shortcut manager |
| `Super+L` | Lock the session with the custom Quickshell locker |
| `Super+E` | Dolphin |
| `Super+W` | Wallpaper and widget preset picker |
| `Super+Shift+S` | Select a region, save the screenshot and copy it to the clipboard |
| `Super+MouseForward` | Screenshot picker: region, window, OCR |
| `Super+Q` | Close focused window |
| `Super+S` | Toggle tiling for the current workspace |
| `Super+F` | Fullscreen with client chrome |
| `Super+M` | Maximize/restore |
| `Super+Up` | Maximize the focused resizable window |
| `Super+Down` | Restore a maximized window; otherwise minimize it |
| `Super+D` | Show desktop; press again to restore the windows hidden by this action |
| `Super+Left/Right` | Focus previous/next window |
| `Super+Ctrl+Left/Right` | Reorder windows |
| `Super+Shift+Left/Right` | Previous/next widget preset |
| `Super+Shift+D` | Hide all widgets; press again to restore the previous preset |
| `Super+Ctrl+Up/Down` | Switch workspace |
| `Super+Shift+R` | Reload compositor configuration |
| `Super+Shift+Q` | End compositor session (save your work first) |

`Super+K` opens the original searchable shortcut list. `Super+Shift+K` opens the shortcut manager. Select a system action to change its
combination, disable it, or restore the default. Add a named shell command with its
own combination, then edit or delete it from the same list. Changes are saved to
`shojiwm/shortcuts.json` in the installed configuration; press `Super+Shift+R` to
apply them. `Super+K`, `Super+Shift+K`, compositor reload and session exit remain reserved so the
manager and recovery controls stay reachable. Alt+Tab and Alt+Shift+Tab also stay
fixed because the switcher commits on Alt release. The installer preserves this local
file and never publishes personal commands.

Touchpad: three fingers switch workspaces (vertical) and scroll a tiled workspace
(horizontal). Where there is nothing to scroll (a floating workspace, or every tile
already fits) a three-finger swipe left or right switches to the next or previous
window instead.

Four fingers up open the window overview: the windows of every
workspace of each monitor shrink into rows, workspace by workspace, tiles beyond
the screen edge included.
Click a window to switch to it; click elsewhere, press Escape or swipe four fingers
down to close. The windows follow the fingers, and the travel and flick thresholds
are the constants at the top of `shojiwm/src/overview.ts`. Check the logic with
`node dotfiles/scripts/check-overview.mjs`.

Keyboard layouts are `us,ru`, toggled with Alt+Shift. Change the input configuration
for your languages and pointer/trackpad preferences. The public setup does not
autostart a VPN or reference the author's application profiles.

## Session lock

The Home Zone profile includes a lock button; `Super+L` starts the same independent
Quickshell locker. Password entry is shared across outputs. Panel reloads do not
restart an active lock. Run `python3 ~/.config/shoji-shell/lock/launch.py --check`
and `--preview` before the first manual lock. Automatic idle/sleep locking is not
enabled. See [the locker guide](../config/shoji-shell/lock/README.md) for PAM
requirements, validation and recovery if the locker crashes.

## Monitors, wallpaper and presets

Open the system panel → **Мониторы** (Monitors) to arrange outputs, choose the
primary screen, refresh rate and scale. Mode/scale changes require confirmation
within 15 seconds or they roll back. Confirmed settings are kept locally in
`shoji-shell/monitors.json`; the installer preserves them on upgrades. See
[monitor settings](monitors.md) for controls, fallback behavior and validation.
Without a saved profile, connected outputs use their best mode, automatic
extension and scale 1. `SHOJI_PRIMARY_OUTPUT` supplies the initial primary choice;
the saved monitor profile takes precedence.

The wallpaper library defaults to `~/Pictures/Wallpapers`; `SHOJI_WALLPAPERS` can
override it. Your wallpaper collection is not part of this repository. A neutral
SVG is used when no wallpaper has been selected. The picker reads common raster
image formats and uses Pillow to cache thumbnails.

Images and animated wallpapers can each be organized into named groups, such as Night, Morning, Anime
or Landscapes. In `Super+W`, use **Новая группа** (New group) to name a collection
and select its wallpapers, then choose it from **Группа** (Group) above the carousel.
**Изменить** (Edit) changes its name or membership; **Все изображения** (All images)
returns to the full library. A wallpaper can belong to several groups. Group selection
is manual and remembered between sessions; selecting a group does not apply a
wallpaper until Enter. See [wallpaper groups](wallpaper-groups.md) for keyboard
controls and local-state details.

`Super+W` applies **both** the selected wallpaper and the selected widget preset,
regardless of which row currently has keyboard focus. Preset cards include small
layout previews; disabled integrations are filtered out. State is written to the
installed `shoji-shell/wallpapers.json`, not to the repository.

| Preset | Widget set and position (when integrations are enabled) |
| --- | --- |
| Empty / Без виджетов | No widgets; first in the picker and first-run default |
| Home Zone | Animated clock mascots, calendar, local system profile and account tiles behind the existing opt-in flags |
| Gaming Home Zone | Home dashboard and game/process telemetry on the rightmost output |
| Default / Текущая раскладка | Limits top-left, sessions mid-left, DeepSeek API bottom-left, GitHub top-right, Hermes top-center, music and Neko bottom-right |
| Bottom HUD / Hermes снизу | Hermes above the dock with chats opening upward; limits bottom-right with music above; GitHub top-right; sessions bottom-left; no DeepSeek or Neko |

These are different widget **sets**, not only different coordinates. Placement is
defined in `WidgetLayouts.qml`. Changes animate through the wallpaper transition
and `WidgetWaveLoader`; a moving widget keeps an outgoing snapshot while its new
position appears. Preserve this lifecycle when adding presets.

The optional weather panel is separate from the preset widget maps and is hidden
for the empty preset. It requires two user-configured locations.

## Appearance and icons

`shoji-shell/Theme.qml` owns the Mocha palette, mauve accent and Noto Sans UI font.
Walker has a matching CSS palette and the same fixed grain tile. The public Ghostty
configuration uses `monospace`; select an installed font there if desired. The
cursor uses `XCURSOR_THEME` or Adwaita; personal cursor assets are not bundled.
While a cursor effect (liquid or ring) is on, ShojiWM switches to the transparent
`shoji-hidden-cursor` theme and the shader draws the pointer under panels; over
Top/Overlay layers (panel, dock, menus) the normal pointer returns. The effect stays
out of the single top overlay slot used by night colour and screen shaders. The shader
also reads the cursor shape a client asks for (pointer, grab, resize, splitter, text,
not-allowed) and morphs into a matching form; this needs a compositor that reports
`cursor` in pointer move events, older builds just keep the plain drop or ring. Apps that
draw their own cursor surface still show it over their windows.

The `Shoji` icon theme inherits Papirus Dark. Add custom flat SVG app icons under
`$XDG_DATA_HOME/icons/Shoji/scalable/apps/`, named for the application's `Icon=` value.
Only the theme index is supplied; no installed application desktop files are copied.
Lucide remains the separate monochrome set for system controls.

Quickshell chooses Shoji via its pragma. For GTK/Walker, select Shoji in your theme
settings, or merge `gtk-icon-theme-name=Shoji` into the `[Settings]` section of your
GTK settings files. On a desktop using GNOME interface settings:

```bash
gsettings set org.gnome.desktop.interface icon-theme Shoji
```

If an already-running shell retains missing-icon textures after installing a theme,
restart that shell when convenient. The dock maps GSR's `gsr-ui` app ID to its
`gpu-screen-recorder` desktop entry. Other apps use native desktop-entry lookup.

## Launcher, terminal and optional tools

Walker favorites live in `walker/favorites.toml`. Each item has `label`, optional
`icon`, and exactly one of `desktop` or `command`. `terminal=true` runs a command in
Ghostty through interactive Bash. Commands are trusted local code; do not paste
credentials into them. Favorites are rows with explicit application/script tags,
slightly stronger tints than ordinary results, and no hover tooltips.

Clipboard history keeps the last 100 texts and images unencrypted in `~/.cache/elephant`.
Copies marked with `x-kde-passwordManagerHint` are skipped; other secrets are stored.

Safe defaults include Terminal and Files. Commented examples cover Telegram,
Brave and `codex-resume-ghostty`; install the corresponding applications first.
The author's Bluetooth recovery alias is not shipped because its exact device
and privileged recovery actions are machine-specific.

Ghostty's config retains the Mocha styling and physical-key EN/RU shortcuts. It
expects Bash; change `command` and `shell-integration` together for another shell.
The screenshot helpers use slurp, grim and wl-clipboard. With X11 available,
`python-pyside6` also keeps the PNG in the X11 clipboard for terminal clients
such as Codex and Claude Code; the Wayland clipboard remains available to native apps.
Local Bash shells launched by a persistent headless server such as Herdr may
miss the graphical environment. Source `~/.config/shojiwm/scripts/desktop-environment`
from `.bashrc` to fill missing display variables from the systemd user manager.
Already-running CLI agents must be resumed from a shell with the corrected environment.
Brightness uses `brightnessctl` for internal displays and DDC/CI with `ddcutil`
for external displays; grant access through your distribution's
normal device rules if needed. It does not silently change permissions.

## Known interaction issue: GPU Screen Recorder

The fullscreen GSR overlay can hold X11 pointer/keyboard grabs while still open
under this compositor. Authme's contents recovered when the recorder was terminated;
changing Authme's rendering flags had not helped. Hide the overlay when returning
to applications. If input remains captured, finish recording and exit the recorder.
No Authme workaround or recorder autostart is installed by this bundle.

## October 12 controls

See the [desktop update](update-2026-10-12.md) for the widget editor, Alt+Tab,
local activity accounting, night filter, optional automatic sleep and screenshot
fallback. See [session setup](session.md) for the separately installed login entry.

## Portable widget output roles

The layout editor stores **Primary** and **Secondary** output roles for the first
two screens. These follow a changed primary choice rather than pinning a layout
to connector names. A secondary widget remains absent while no second screen is
connected. Dragging to additional screens retains their explicit connector name.
Saved live wallpaper layers that require disconnected outputs are suspended;
independent layers on connected screens remain usable and suspended layers return
when their outputs reconnect.

The Alt+Tab helper reads synchronized modifier state when its window gains focus,
so releasing Alt before that window maps still completes the selection. It keeps
the normal Qt key-release path for later releases. See the native build step in
[installation](install.md).
