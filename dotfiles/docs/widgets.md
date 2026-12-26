# Optional widget integrations

The appearance works without any account. All account/session integrations and
weather are **disabled by default**, including on a machine whose CLIs are already
authenticated. Presets define placement; `Settings.enabled()` is an independent
permission gate before widget loaders become active. Python/Node collectors also
refuse direct execution unless their own enable flag is set.

Copy the example into the **installed**, local shell directory:

```bash
cp "${XDG_CONFIG_HOME:-$HOME/.config}/shoji-shell/integrations.env.example" \
   "${XDG_CONFIG_HOME:-$HOME/.config}/shoji-shell/integrations.env"
chmod 600 "${XDG_CONFIG_HOME:-$HOME/.config}/shoji-shell/integrations.env"
```

Edit only the flags you want, then restart the shell when ready. `scripts/start-shell`
sources this trusted shell file before starting Quickshell. Never source a stranger's
integration file. It should contain flags, paths and optional weather locations,
not API keys. CLI authentication remains owned by each locally installed CLI;
DeepSeek reads a separate local key file after explicit opt-in.

| Flag | Prerequisites and access after opt-in |
| --- | --- |
| `SHOJI_ENABLE_GITHUB=1` | `gh` logged into **your** account; reads notifications, PRs, issues and discussion replies. Does not mark notifications read. Writes a local cache. Also enables the «GitHub · проекты» widget: your three most recently pushed repositories. |
| `SHOJI_ENABLE_TICKTICK=1` | `ticktick` CLI (`@ticktick/ticktick-cli`) logged into **your** account and `jq`; reads every project and shows open tasks tagged `📈цели` due from two days ago to a month ahead on a day timeline with one lane per project. Undated goals are listed without a position. Clicking a goal opens it in the TickTick web app. Also enables «TickTick · задача»: type a title and press Enter to create an all-day task due today in the inbox (uses `timedatectl` for the time zone). And «TickTick · сегодня»: open tasks due today, except the inbox, «Другое» and archived projects; clicking one opens it in the web app. «TickTick · просрочено» uses the same lists and shows overdue tasks with their deadlines, oldest first. All-day tasks appear there on the following day. Add it from «Раскладки и виджеты». |
| `SHOJI_ENABLE_DEEPSEEK=1` | Your DeepSeek API key in a separate private file; polls balance, caches locally and estimates spend from observed decreases. Does not submit model requests. |
| `SHOJI_ENABLE_LIMITS=1` | Node.js and your installed/authenticated Codex or Claude Code; Codex uses its local protocol adapter, Claude uses the local OAuth credential store and a five-minute shared cache. Missing providers show unavailable. CLI token refresh may update the CLI's own credential store. |
| `SHOJI_ENABLE_SESSIONS=1` | Your local Codex/OpenCode session stores; reads titles and working-directory metadata. Clicking a session copies its resume command using `wl-copy`; it does not run it. Widget archiving writes its own local SQLite index. |
| `SHOJI_ENABLE_HERMES=1` | A compatible Hermes checkout/venv with `tui_gateway.entry`; starts only when you submit a message. It is a real agent with your configured tools, permissions and model costs. |
| `SHOJI_ENABLE_ACTIVITY=1` | Enables local application/time accounting. Stores app IDs and intervals locally; pauses on lock, disconnection and idle. No window titles or browser history are collected. |
| `SHOJI_ENABLE_WEATHER=1` | `SHOJI_WEATHER_CITIES` with exactly two `[id,name,latitude,longitude]` entries. Sends those coordinates to Open-Meteo; no API key is required. |

Hermes uses `${HOME}/.hermes/hermes-agent` by default; override `SHOJI_HERMES_ROOT`.
Its adapter expects JSON-RPC methods such as `session.create`, `prompt.submit`,
`session.interrupt` and approval/secret response messages. An arbitrary Hermes
release is not guaranteed to implement this protocol. The desktop bundle does
not install an agent, enable tools or copy any model configuration for you.

The limits and session adapters track particular CLI protocols/schema versions;
those can change independently of the desktop. Check their source when updating
a CLI. A missing quota is not a zero balance. No token is supplied in this repository.

## DeepSeek API balance

Vast.ai tiles have been replaced by DeepSeek balance and estimated spend in
Home Zone and the default preset. Set `SHOJI_ENABLE_DEEPSEEK=1` locally, then put
your key in the installed `shoji-shell/deepseek-api-key` with mode `600`, or set
`DEEPSEEK_API_KEY_FILE` to an existing private file. `DEEPSEEK_API_KEY` is also
accepted from the local process environment; do not put it in repository files
or command arguments. The installer preserves the default key file on reinstall.
No key is supplied by the stack, and the collector refuses execution before
reading credentials or accessing the network unless the flag is exactly `1`.

The collector polls the balance endpoint at most once per minute per key and
writes an atomic private ledger under `$XDG_STATE_HOME/shoji-shell/deepseek`.
USD and CNY are kept separate. Spend is marked **≈**: it accumulates observed
balance decreases since the first sample for that key/currency, rather than an
invoice or monthly billing total. Top-ups between samples can hide usage.
Changing currency resets the estimate; removing the local ledger starts a new
observation period. Missing keys, authentication errors and stale data are shown
without printing raw responses or credential details.

## Sessions and provider status

The sessions widget now has Codex and OpenCode tabs. OpenCode metadata is read
from `$XDG_DATA_HOME/opencode/opencode.db` in read-only mode; archived sessions
and child sessions are excluded. The widget copies `opencode --session <id>`
from the session's directory, and never starts the agent. Its own archive remains
separate from OpenCode's database.

Quota displays query Codex and Claude Code; OpenCode sessions do not imply an
OpenCode quota source. Claude reads `.credentials.json` from `CLAUDE_CONFIG_DIR`
(default `~/.claude`) only after the limits opt-in. It queries the provider usage
endpoint without following redirects or refreshing credentials, and caches quota
responses privately for five minutes. Credential-file changes invalidate the cache. The public status row selects OpenAI, Claude and DeepSeek. Legacy
Grok/Kimi parsing remains available in the quota adapter for explicit reuse, but
these widgets do not launch those CLIs.

## Music and battery

Music uses standard MPRIS metadata from browser/web players and Telegram. The widget adds
previous/play-pause/next and seek controls when the chosen player supports them,
and retains a paused player so playback can resume. It prefers the captured
process ID; ambiguous players or a MateEngine capture do not receive browser
transport commands. Controls can work without a spectrum capture. The spectrum
uses a local PipeWire/PulseAudio recording stream and NumPy FFT processing;
it does not upload audio. Neko still reacts to the music energy. Private music
catalogs, artwork paths and site-specific adapters are not included.

The battery panel uses UPower for charge, health and time estimates. Its panel
button is hidden when no battery is present. With `power-profiles-daemon`
available, it lists the supported profiles and invokes `powerprofilesctl set`
when you choose a profile. At 15% on battery the shell shows a centre-screen
alert with a blurred backdrop and switches to `power-saver`. The alert stays
until you press “Понятно” or connect power. After acknowledgement, it repeats
when the charge drops another 5 percentage points from the confirmed level.
Plugging in the charger restores the previous profile unless you picked another
one meanwhile. Missing service/access errors are shown locally.

The Yandex Station widget (`Колонка Яндекс`, widget editor) finds the speaker on the LAN by
MAC (ARP, then a /24 ping sweep) and polls its player over SSH `:2222` every 4 s. It shows the
track, progress and state, with play/pause, previous/next, stop, shuffle/repeat (`mpc`), a track
list from `~/Music` with albums (its subfolders; starting a track from another album restarts
`music_server.py` with that folder as `MUSIC_DIR`), a volume slider with mute (`amixer sset Master`), a button that streams PC
audio to the speaker (`play.sh --live`, needs `kolonka-live-audio.patch` applied to `alice-music`;
several seconds of delay), a voice-helper (`desktop-voice` user unit) toggle and an SSH terminal.
`play.sh`/`stop.sh` come from `$KOLONKA_DIR/alice-music` (default `~/Work/kolonka-lite`).
The MAC is set in `kolonka-widget.py`; the `musicctl status` (mpc-style) parser is unverified
against a live speaker.

Local caches and session metadata can contain private repository names, discussion
titles, rental labels and prompts. They are not publication material. Do not copy
`~/.cache/shoji-shell`, `~/.local/state/shoji-shell`, CLI homes or `integrations.env`
back into this repository. Disable integrations before recording a public demo.

## Widget source references

This export keeps the existing desktop design system. The standalone DeepSeek
card follows `VastWidget.qml`/`WidgetSurface.qml`: 286-pixel width, 16-pixel content
inset, compact rows, existing grain and the Mocha ink/muted/danger roles.
`HomeAccounts.qml` supplies the balance and estimate labels; `ActionButton.qml`
supplies the cabinet action and focus/hover behavior. Refero's bundled craft
focus guidance informs retaining named controls and visible focus states.
The installed music and battery components retain their existing visual treatment.

| Decision | Reference and role |
| --- | --- |
| Card width, insets and row density | Existing standalone account widget |
| Mocha text, surfaces and stale/error indicator | `Theme.qml` and `WidgetSurface.qml` |
| Approximate-spend label and local error text | Installed Home Zone account tiles |
| Named action and keyboard focus | `ActionButton.qml`, Refero craft focus guidance |

A synthetic offscreen preview checked available, missing-key and authentication
error states without enabling the account collector. The layout and colors were
compared with these source references; no personal desktop screenshot is bundled.

## Local activity accounting

Activity accounting is off until `SHOJI_ENABLE_ACTIVITY=1` is set in the installed
integration file. Both the QML collector and its direct Python entrypoint enforce
this choice before creating history or probing desktop state. After opting in,
`Super+Ctrl+T` pauses/resumes tracking; the pause also ends on the first input after 5 idle minutes. Viewing mode keeps passive viewing time
and inhibits this shell's optional automatic sleep. Activity history stays in
`$XDG_STATE_HOME/shoji-shell/activity.sqlite3`; it is never part of the source.

## Widget groups

A custom layout can put several widgets in one place, like a stack on a phone.
Open «Раскладки и виджеты», select a widget and choose its «Группа»: «Новая
группа» starts one, an existing group adds the widget to it, «Без группы» takes
it out. Members of a group share one placement, so dragging any of them moves
the whole group.

On the desktop a strip of tabs with the members' names stands at the group's
own place and the members move 36 px clear of it: below the strip, or above it
when the group is anchored to the bottom edge. A vertically centred group is
laid out from the top of its tallest member, so the strip never moves when
members of different heights come and go. Click a tab, or turn the wheel over
the strip, to switch. The members that are not shown
are unloaded: their collectors stop and unsent input is lost. Hermes is a
separate window and is only hidden, so its chat survives.

- Members take the width of the widest member; heights stay their own. «Котик»
  and Hermes keep their own width.
- A layout holds at most six groups. Built-in presets have none; editing a
  preset already turns it into a custom layout.
- Members whose integration is disabled are skipped and do not widen the group.
  A group with fewer than two available members shows no tabs and keeps its
  plain placement.
- The chosen tab is remembered until the shell restarts.
- Tabs follow the order in which widgets joined the group. To reorder, take a
  widget out and add it again.

`scripts/check-widget-layouts.mjs` covers the group data. The strip and the
editor row were exercised in an offscreen Quickshell with stub singletons, not
on a live compositor.

## Phone camera

«Камера телефона» needs no account or flag. It runs `scrcpy --video-source=camera`
(scrcpy 2.0+, Android 12+, USB debugging allowed on the phone) and opens the camera
in its own window. «Запись» saves the video with the phone microphone to
`~/Videos/phone-camera-<date>.mp4`; «Стоп» or closing the window finishes the file.
The front-camera preview is mirrored, the recording is not. «Вертикально» rotates the
sideways camera sensor for an upright phone; «Горизонтально» keeps it as is.
