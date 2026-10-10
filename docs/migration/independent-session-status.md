# Independent session preparation status

Date: 2026-10-10. Stage 1B is **pending deployment**, not accepted on the host.
Publication source and isolated staging have been prepared. Installed compositor
and shell configuration, user services and the system login entry were not changed.

## Prepared behavior

- Private PID/UID/start-time/boot ownership, one graphical login per UID, explicit
  readiness and a bounded compositor/service cleanup lease.
- An independent target owning Elephant and four portal services; legacy session
  targets and other users' managers remain outside its scope.
- Token-gated native startup and the existing native logout helper; legacy entry,
  panel/polkit supervision and unrelated monitor configuration are preserved.
- An explicit session component, minimal two-file migration, private metadata
  backups and rollback refusing conflicting later edits.
- A fixed SDDM Exec through a user-site Python bootstrap, tested against the
  installed session script's raw `exec $@` behavior without launching a compositor.

## Verification

The standard-library session suite reports 47 tests: 46 passed, one real Unix
socket test skipped because the sandbox rejects bind. The operator subsequently
reported all 47 tests passing on the host without skips and offline systemd loader
PASS. These close those two source verification gates. The staged privacy scanner
reports zero findings. True Qt qmllint exits zero for the changed component;
baseline and changed file share the existing QProcess::ExitStatus dependency and
unused QtQuick.Layouts diagnostic categories. Desktop standardized fields
validate; the installed validator separately rejects the SDDM DesktopNames
extension, which is retained and documented.

One fresh independent final reviewer found one Critical and four Important
issues. All five were reproduced with failing tests and corrected in one fix
pass: SDDM launch parsing, partial environment import, interruption during child
publication, concurrent rollback edits and unreviewed effective unit overrides.
Additional regressions cover late readiness and foreign environment changes.
No minor findings were deferred. This is code review evidence, not host acceptance.

## Decisions and practical costs

- Native worktree creation failed outside the repository context; Git created the
  isolated worktree at the approved base. Cost: no native harness attachment.
- Unix socket tests require the host because sandbox bind is denied. Cost: real
  peer integration remains unverified until that test runs without skipping.
- Offline systemd verification cannot create its sandbox lookup sockets. Cost:
  loader acceptance requires a host run before application.
- TypeScript compiler was not found in the local environment. Cost: typecheck
  remains a prerequisite before application. The actual Qt linter was found;
  same-directory baseline comparison corrected an initial binary/path mismatch.
- Only services activated during owned startup are restarted after environment
  import. Cost: activation races still need host characterization; new services
  avoid an unnecessary second start.
- Installer/migration share one transaction module. Cost: a shared defect could
  affect both tools; conflict regressions exercise both rollback paths.
- DesktopNames is retained for SDDM despite the validator's extension diagnostic.
  Cost: its display-manager environment effect still needs host proof.
- The initial quoted absolute Exec was incompatible with SDDM. A fixed
  `/usr/bin/python3 -P -m tab_stack_session start` uses an opt-in user-site
  bootstrap. Cost: Python version/user-base changes require preview and reinstall;
  user-site imports must be enabled.
- Any additional drop-in, including packaged overrides, is refused by default.
  Cost: legitimate distribution overrides need a future reviewed policy.
- Compositor/panel/polkit cleanup, portals, TSX reload, relogin/cold boot and
  recovery were set aside by the reviewer for actual host acceptance. Cost:
  their runtime contracts remain unproven by source checks.
- Native sockets, systemd loader and TypeScript were set aside as unavailable
  verification gates. Cost: dependencies cannot yet be called validated.
- The privileged operation was set aside until the concrete host destination and
  prerequisites can be checked. Cost: administrative installation is unfinished.

## Pending host evidence

A private read-only check recipe has been prepared for the operator. It performs
source tests, offline unit verification, Qt lint, compiler discovery/typecheck,
native logout availability and selected unit state reads. It does not install,
reload, start/stop services or log out. The supplied output confirms host tests,
offline systemd and the same baseline QML diagnostics. Elephant remains active
from its legacy user unit; both old graphical targets and Omarchy sleep-lock are
inactive. The independent target has no fragment yet, as expected before install.
The next operator report confirms native logout availability and absence of tsc.
TypeScript remains unconfirmed. A private recipe downloads pinned TypeScript 5.9.3
into isolated tool state, checks the npm registry SHA512 and runs only --noEmit;
no system package or project dependency is installed. Agent DNS is unavailable,
so operator execution is pending. The private recipe now prints explicit compiler/final status
and disables the systemctl pager.

User installation and a root-owned system entry require all prerequisites,
fresh backups and a reviewed concrete recipe. Then observe one panel/polkit/
Elephant, correct display values, working launcher/file picker, native logout
cleanup and relogin. Record cold boot, clean-user installation, panel/locker
recovery and guarded rollback separately. Remaining Stage 1A acceptance is not
closed by this preparation.
