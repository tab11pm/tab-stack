# Working on these dotfiles

Read `README.md`, then the relevant page in `docs/`. `sources.json` pins the public
source dependencies. The expected compositor is howdeploy/ShojiWM's pinned
`main` revision, not an arbitrary upstream build. The dated desktop branch is
an archival snapshot.

- Apply requested desktop changes to the installed configuration as well as the
  publication source unless the user specifies one target. Transfer only the
  relevant changes and verify that the result is available in the running desktop.
  For a requested widget, make it visible in the user's layout while preserving
  their other widgets and the built-in presets.
- Never copy a home directory, full `.config`, CLI auth files, browser profiles,
  caches, logs, session databases or integration settings into this tree.
- Preserve opt-in gates in `Settings.qml`, all collector entrypoints and Hermes.
  Do not enable an account integration simply because a local CLI is authenticated.
- Do not put API keys/passwords in app launch arguments, examples, fixtures or
  Git history. Use the installing user's CLI credential stores after authorization.
- Preserve the existing preset sets and the empty preset first. A layout change can
  alter membership as well as position. Wallpaper and preset selections apply together.
- Before changing animations, follow events, capture lifetime, progress, visibility
  and input. Keep outgoing widget snapshots and CSD/SSD/fullscreen behavior intact.
- New desktop widgets follow `config/shoji-shell/AiLimitsWidget.qml` and the
  "Building a desktop widget" section of `../skills/shojiwm/SKILL.md`. Use
  `WidgetSurface` for the background and Lucide `PanelIcon` icons, never emoji.
- Compositor GLSL and Qt GLSL have different ABIs. See `docs/shaders.md`; do not
  compile compositor shaders with `qsb` or paste Shadertoy entrypoints unchanged.
- The launcher theme requires the patch in `patches/walker/`; retain native app-icon
  loading and explicit application/script tags. Do not assume stock Walker is enough.
- Shell scripts are user-level unless documented otherwise. Use the shell's
  hot reload when available. A desktop change request covers reloading the shell
  if needed to show the result. Get separate permission for a full installer,
  compositor reload, unrelated service restart or window manipulation.
- Run checks only when authorized. Use `--target-home` for an isolated installer
  check; never test installation over a working desktop. Separate source checks,
  shader compilation, live rendering and user validation in the handoff.
- Before publication, inspect the exact staged paths and run the privacy checker
  on index blobs. Keep GitHub prose in English. Preserve component licenses and
  attribution; do not declare all copied third-party material to be MIT.

For reusable workflows, see `../skills/shojiwm/SKILL.md` and
`../skills/shoji-shaders/SKILL.md`, relative to this directory. No private Wiki is needed.
