# Independent session preparation status

Updated: 2026-10-14. Stage 1B is **installed, partially accepted on the host**.
The operator reports readiness PASS and two successful logout/relogin cycles
without reboot after the completed-session guard correction. The corrected
read-only status command also passed on the host. These checks need no further
login cycle without a new reason. Full Stage 1 acceptance and clean-Arch migration
remain incomplete. The dated sections below preserve the investigation history;
this checklist supersedes their older pending/failure statements.

## Current acceptance checklist

| Check | Evidence and remaining work |
| --- | --- |
| Scoped installation and login entry | Installed with private guarded backups; legacy ShojiWM entry retained. Monitor hook and MRU/Alt+Tab preserved. |
| Startup/readiness and display peer | Operator host PASS: own target and five services active/running; corrected check verifies actual compositor peer and selected manager values. |
| Native logout/re-entry | Operator reports two successful cycles without reboot. Completed-session exception accepted; no repeat requested. |
| Detailed post-logout isolation | Earlier TTY snapshot confirmed stopped units, cleared selected systemd display values and living manager after manual normalization. Fresh automatic-cleanup/audio/keyring/D-Bus evidence is still separate; record at a natural exit. |
| Launcher/file opening | Operator reported working widgets/app launch and browser photo opening. Explicit portal file-picker and per-process display ownership remain separate checks. |
| Single compositor/panel/Elephant | Operator's read-only snapshot: one each. This is process-count evidence; panel display ownership remains separate. |
| Legacy targets/services | Operator snapshot: graphical-session.target, graphical-session-pre.target and omarchy-sleep-lock.service all inactive. Own target and all five services active/running. |
| Polkit agent count | Focused operator snapshot found exactly one polkit-kde-auth candidate with all four UIDs matching the desktop user and ShojiWM as parent. Reading /proc/PID/exe returned EACCES, explaining the earlier zero executable-verified count. Process presence/parentage confirmed; exact executable identity, display ownership and successful authorization remain unverified. No agent launched or restarted. |
| TSX reload | Operator host lifecycle PASS: readiness preserved, own services active, legacy targets inactive, same process PID/start identities and same unit states/MainPIDs/activation timestamps; one new successful reload event and zero failures. The operator also explicitly confirmed preserved windows, panel, Alt+Tab/MRU and monitor layout. Lifecycle and visual reload acceptance PASS; no repeat requested. |
| Independent lock PAM selection | Installed launcher `--check` selected bundled `shoji-lock`, and the operator confirmed the requested wrong/correct password check worked on 2026-10-14. Live rollback and other Stage 2 scenarios remain separate. Do not repeat the accepted password check without a new reason. |
| Panel crash/recovery and locker isolation | Unlocked and secure-lock panel recovery lifecycle PASS; operator confirmed the desktop stayed hidden until password entry and worked after normal unlock. Night-filter repair confirmed. No repeat panel-failure test requested. |
| Cold boot without kisa launching Hyprland/Omarchy | Pending explicit observation; administrator's separate session is outside this check. |
| Clean-user / clean-Arch installation | Pending; staging a temporary home is not a clean operating system. |
| User rollback guards | Fresh staging rehearsal PASS with the two original backed-up integration files: later edit refused without partial restore, reverse-order rollback restored bytes/modes/ownership, added component files removed, MRU/monitor hook preserved. Live files unchanged. |
| Live recovery and privileged greeter/entry rollback | Pending a separately agreed window; preserve private backups and exact reverse order of helper updates. |
| Source verification | Fresh 60-test suite: no failures, one sandbox Unix-socket skip. Earlier host socket/systemd-loader and strict TypeScript gates passed; no new host rerun claimed. |

The process/legacy-target snapshot described in
[the session guide](../../dotfiles/docs/session.md#remaining-acceptance) now has
the operator evidence above. The focused polkit snapshot also confirms one named
compositor child; the original reader's executable-access requirement explains
its inconclusive count. There is no evidence requiring another agent launch or
session transition. The operator's TSX reload snapshot now confirms lifecycle
preservation without a process or service restart. The operator also confirmed preserved visual behavior. Panel crash recovery,
locker isolation and clean-Arch portability remain separate checks.
Detailed cleanup isolation can be recorded at the next natural logout rather
than triggering another transition. The sandbox's isolated process namespace and denied user bus explain
why the agent cannot collect that snapshot itself; its status refusal is not a
new diagnosis of the operator's working desktop.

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
- TypeScript was initially unavailable. The operator downloaded private pinned
  TypeScript 5.9.3 with registry SHA512 verification. All six reported errors
  reproduced at the original base and were corrected in publication source:
  mapped scalar aquarium uniforms, an explicit snow vec4, numeric rectangle
  reads and parent-ID annotation. Full strict `tsc --noEmit` now exits zero.
  Real installed ShojiWM signals also passed an update/reset probe for the
  mapped uniform pair. Cost: GPU rendering remains a separate host check;
  these three source files were not copied over installed configuration.
  The actual Qt linter was found; same-directory baseline comparison corrected
  an initial binary/path mismatch.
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
  verification gates. Cost: those gates required separate host/tool evidence, now obtained; live
  lifecycle acceptance remains pending.
- The privileged operation was set aside until the concrete host destination and
  prerequisites can be checked. Cost: the separate administrative installation needed operator execution,
  now reported and byte-verified; runtime acceptance remains unfinished.

## Pending host evidence

A private read-only check recipe has been prepared for the operator. It performs
source tests, offline unit verification, Qt lint, compiler discovery/typecheck,
native logout availability and selected unit state reads. It does not install,
reload, start/stop services or log out. The supplied output confirms host tests,
offline systemd and the same baseline QML diagnostics. Elephant remains active
from its legacy user unit; both old graphical targets and Omarchy sleep-lock are
inactive. The independent target has no fragment yet, as expected before install.
The next operator report confirms native logout availability and absence of tsc.
The pinned private compiler is now available and full source typecheck passes
after the baseline fixes described above. No system package or project dependency
was installed. Fresh session tests still report 47 total with the one sandbox
socket skip; the earlier unsandboxed operator run closes that socket gate. The
private read-only recipe uses the verified compiler when no global tsc exists,
prints explicit final status and disables the systemctl pager.

User files and the root-owned system entry are now installed with private
backups and verified bytes/modes. Remaining acceptance must observe one panel/polkit/
Elephant, correct display values, working launcher/file picker, native logout
cleanup and relogin. Record cold boot, clean-user installation, panel/locker
recovery and guarded rollback separately. Remaining Stage 1A acceptance is not
closed by this preparation.

## Observed host failure and correction

The first report came from the legacy ShojiWM entry, as confirmed by
DESKTOP_SESSION and absence of the wrapper token. Later native startup created
its ownership record and a pre-import lease, but stayed in `starting` with the
target inactive. The operator experienced a black screen and returned to legacy
ShojiWM. The documented 90-second readiness deadline can terminate the owned
compositor after such a failure; no subsequent source check launched or closed
the desktop.

The operator's selected environment confirmed systemctl's dollar-single-quote
format for QT_QPA_PLATFORM. The original shlex parsing retained the leading dollar
and made the post-import equality check fail. A regression using the real parser
in the readiness/cleanup path reproduced the refusal, then passed after safe
string-literal decoding. No shell evaluation is used. Additional cases cover
escaped quotes, backslashes, hex/octal escapes, Unicode, literal substitution
text, malformed selected values and ignored unrelated assignments. Fresh suite:
50 tests, 49 passed and one sandbox Unix socket skip. The corrected Python helper
was installed through a single-file guarded transaction with a private backup.
No TSX/QML changes, service operations or compositor restart accompanied that fix.

The private pre-login check also wrongly required a runtime directory after all
user logins ended. Local PAM inspection confirmed su has no pam_systemd while
SDDM includes it through system-login. The check now treats absent runtime as
expected, checks installed unit files offline, and leaves live manager checks to
the actual login. No runtime directory was manually created and PAM was not edited.

## First successful independent login

After the parser correction, the operator reported `Independent session
readiness: PASS`, an active tab-stack-session.target and running Elephant plus
all four portal services. Session type remains Wayland and DesktopNames remains
ShojiWM by design. The private runtime record independently showed phase `ready`.
This confirms first startup and readiness, rather than completion of the entire
Arch migration. Panel/polkit process counts, launcher/file chooser behavior,
legacy-target states, native logout cleanup, relogin, TSX reload and recovery
are still pending observed checks.

## Native logout acceptance remains failed

The operator's TTY snapshot showed the independent target and four desktop
services inactive, the GTK portal in failed state, removed ownership metadata
and cleared old selected systemd values. The manager remained alive but degraded.
The prior-boot GTK journal confirms a broken display connection and exit status 1.
The operator also reported a black screen when returning to the greeter and
recovered through a reboot. GTK's failed state does not by itself explain that
greeter failure. Source cleanup considers inactive/failed services non-running;
the stricter private acceptance check intentionally did not call this PASS.
The system SDDM journal is still required to diagnose the return path. No further
session transition or service reset is authorized by this evidence alone.

## Greeter journal and scoped cleanup correction

The operator supplied the privileged prior-boot SDDM journal. After tab-stack
exit, SDDM successfully started Xorg and its greeter on VT2 and received the
greeter connection. The compositor had run on VT1. Returning to VT1 from a TTY
therefore could explain the black screen; actual VT selection was not recorded,
so a rendering failure is not ruled out by that journal alone. Recovery
instructions now identify Ctrl+Alt+F2 for the observed greeter VT explicitly.

A focused regression reproduced the failed GTK status surviving cleanup. Source
cleanup now preserves the journal and resets failure status only for already
stopped units in the verified session lease, then verifies they are inactive.
Unrelated failed units are untouched; reset failure keeps a failed-cleanup
marker. Suite: 52 total, 51 passed, one sandbox socket skip. The currently running
wrapper retains its old Python code. A guarded private recipe is prepared to
update the single helper after native logout and normalize the old stopped lease
without restarting a service. Installation and automatic next-session cleanup
acceptance remain pending; a manual status normalization does not prove them.

## Cleanup fix installed and relogin observed

The operator applied the pinned one-helper update from TTY after the old wrapper
exited. The recipe explicitly reset the stopped GTK portal failure status. The
subsequent read-only snapshot showed all six units inactive, ownership metadata
removed, old selected systemd values cleared and the user manager running. The
operator then returned to the greeter and reported another successful tab-stack
login: readiness PASS, own target active, all five desktop services running. The
agent verified the installed helper matches the tested corrected source and the
new private owner record is ready. Widget/app launch and browser file opening
were also reported working during the earlier functional check.

This confirms the guarded update, cleanup after that manual normalization and
relogin. Automatic failed-unit normalization by the newly loaded wrapper has
not yet been observed at its own logout. It can be recorded at the next normal
exit, without another immediate test transition. Process counts, old-target
states, TSX reload, panel/locker recovery and guarded rollback rehearsal remain
separate pending checks; no full clean-Arch migration claim is made.

## Operator correction: return path remains unreliable

The operator clarified that returning directly did not work: a forced power
cycle and logout from the autologged-in tabek account were needed to reach the
working login. The readiness PASS therefore confirms a running session after
recovery, not a successful uninterrupted logout-to-relogin cycle. Greeter return
and relogin acceptance remain failed pending diagnosis. The preceding boot's
user journal shows display connections closing, then the independent target and
services stopping; it does not establish the greeter failure's cause. Its system
SDDM journal requires an operator read with sudo. No further live configuration
change or forced transition was made in response to this report.

The operator further clarified that the greeter was visible on VT2 and the
black screen followed password submission. Wrong-VT recovery is therefore not
an adequate explanation. The supplied system journals covering both exits still
contain no subsequent Login event, so the reported transition cannot yet be
traced to a new wrapper invocation. Warning logs include a Hyprland/Aquamarine
core dump from the administrator's post-reboot logout before a working kisa
login; this does not establish causation for the preceding black screen. The
journal also reports unclean/corrupted files after the forced power cycle.
Existing records are insufficient to diagnose the failure. A bounded private
TTY snapshot recipe now records readiness, unit states, selected display
variables, ownership phase and recent user errors without altering services or
sessions. It is prepared for the next naturally occurring failure, without
requiring another immediate transition. No crash fix or configuration change is
claimed.

## Latest failed login identified; completed-session guard correction

The operator supplied the later SDDM/logind journal. At 23:09:11 logind marked
the old independent session logged out while waiting for remaining processes.
At 23:10:06 SDDM accepted the password, created a new Wayland session and started
the wrapper, which exited with status 1 about 0.1 seconds later. The earlier
snapshot showed complete desktop-service cleanup but the old logind session
still present. The existing same-UID conflict guard rejects that retained
graphical session before starting ShojiWM; this is a separate fast refusal from
the historical 90-second readiness timeout.

A regression reproduced completed logout followed by blocked re-entry. Successful
cleanup now records private runtime receipts, allowing only logind `closing`
sessions cleaned by this wrapper in this boot, with both tracked process
identities gone. Still-live, active, unknown, foreign-boot and failed-cleanup
sessions remain blocked. Receipts for still-present older sessions are retained
through subsequent cycles; disappeared IDs are pruned. The full 57-test suite
passes with one sandbox Unix-socket skip; publication scan reports no findings.

The single corrected Python helper was installed under a pinned old-file checksum
and absent-ownership checks, with a private backup and exact post-install
verification. No unit change, restart, reload or logout was performed. The first
new launch must start after a normal reboot, since the currently used legacy
ShojiWM cannot issue an independent completed-cleanup receipt. Actual successful
re-entry with the new receipt mechanism remains unobserved; no host fix or full
migration completion is claimed yet.

## Re-entry observed; read-only status caller corrected

The operator reports two successful logout/relogin cycles without reboot. Private
runtime metadata shows a ready current session and retained completed-session
receipts, consistent with the re-entry exception working. A subsequent status
check reported Unknown or stale wrapper owner even from a newly opened terminal.
The read-only check incorrectly reused registration authentication, requiring the
calling terminal to inherit the compositor token and ancestry. The user journal
confirms the Elephant launcher uses systemd-run user scopes; those callers need
not belong to that compositor process tree. A preserved agent process also
retained an earlier session's environment.

Status now reads the current private readiness lease and checks live identities,
logind ownership, unit provenance, actual Wayland peer, selected manager values
and active units without requiring registration authority from its caller.
Registration remains unchanged and strict. Regression tests first reproduced
missing/stale caller-token failures and missed manager-environment drift; the
60-test suite now passes with one sandbox socket skip. Publication scan has no
findings. The installed helper was updated with a private backup after an AST
comparison proved only the read-only check function changed. No logout, reload,
restart or other session operation was performed. Corrected host status output
is still awaiting the operator's next read-only command; re-entry evidence and
status-check evidence are recorded separately.

## Corrected host status accepted

The operator reran the read-only acceptance command in the current terminal:
Independent session readiness PASS, own target active, Elephant and all four
portal services active/running, Wayland/ShojiWM environment. Combined with the
two reported successful logout/relogin cycles, this confirms the completed-login
guard correction and the read-only caller correction on this host. No further
transition is needed for those two regressions. Other migration acceptance items
and a full clean-Arch installation remain separate outstanding work.

## Night filter interrupted after lock

The operator reports that unlocking disables the night filter and the control
shows interruption by another screen effect. The installed overlay close handler
clears the applied filter when native cleanup removes it; the shell retains its
unchanged request signature and therefore does not resend it. This local feature
is absent from the publication worktree and was not copied into it.

A two-file installed-config repair now retains the latest validated filter intent
separately from the applied overlay and accepts a display-only resume notification
from the locker after authenticated unlock and an event-loop deferral. Explicit
off and configuration shutdown clear restoration intent; repeated notifications
do not replace active overlays. Authentication conditions remain unchanged.
The implementation does not immediately compete with native overlay cleanup or
restore CRT/aquarium selection. A checksum-guarded transaction preserves both
original files and their modes in private backups; rollback instructions are in
the private application guide. No session/compositor/service restart or automatic
reload was performed.

Regression checks failed on the originals and passed on the repair: native
closure followed by resume, temperature/multi-output preservation, duplicate
notifications, explicit off and shutdown. Existing schedule, hotplug, coexistence
and simulated GPU failure checks also pass. Extracted locker callbacks pass
authenticated-success and rejected-authentication branches; this is isolated
logic verification, not a live PAM test. Qt qmllint passes without warnings with
component dependencies. Deno type checking reports the same two pre-existing
aquarium uniform-type errors on original and modified configurations, with no
new diagnostics. Exact installed bytes and modes match the tested candidates.

The operator subsequently confirmed that the repair works on the desktop after
the requested application and unlock check. The reported night-filter regression
is accepted on this host; no repeat reload or lock cycle is needed for it.
This confirmation does not establish full locker isolation, panel crash recovery
or clean-Arch portability. Stage 1 acceptance and clean-Arch migration remain open.

## Panel recovery scenario prepared

Inspection of the installed configuration confirms a compositor-managed panel
service with restart on failure and the Quickshell crash relaunch disabled.
The locker launches as a detached process with its own configuration path and
disables file watching during a secure lock. These are structural findings,
not host recovery or isolation acceptance.

A private operator probe is ready for the first, unlocked-desktop scenario.
Its default mode is read-only. Explicit recovery mode records readiness,
process identities and unit activation identities, then sends one failure
signal only to the exact current compositor-owned main-panel process via pidfd.
It refuses an existing locker, ambiguous/unreadable identities or missing
prerequisites. It observes a single stable replacement panel and unchanged
compositor, polkit, Elephant and unit state/activation identities. No automatic
fallback launch, session restart, compositor reload or locker action is included.

Six isolated safety/comparison tests pass, including rejecting a non-panel
process without signalling it. The existing 60 session tests pass with one
sandbox socket skip. The sandbox read-only probe refuses unavailable host
ownership before any signal or observation file is created. Actual panel
recovery and visual confirmation remain pending the operator run. A separate
secure-lock scenario will follow successful unlocked recovery; this preparation
does not close locker isolation or start clean-Arch testing.

## Unlocked panel recovery observed

The operator ran the read-only preflight successfully and then the explicit
panel-only recovery probe. It sent one failure signal to the verified main panel
via pidfd and observed one stable replacement panel. Readiness, compositor,
polkit and Elephant identities, owned/legacy unit states, unit process IDs and
activation timestamps were preserved. The private before/after evidence was
independently checked and agrees with the reported lifecycle PASS. No compositor
restart, session transition, manual fallback or lock was part of the probe.

Visual usability of the recovered panel, windows, MRU and monitors awaits
operator confirmation. Secure-lock isolation remains a separate pending
scenario; neither this unlocked test nor the night-filter repair proves it.
No repeat failure test is needed for this lifecycle result.

## Secure-lock isolation preparation

The operator ran the installed locker check successfully: QML loads and
ext-session-lock-v1 is available. It selected the existing system
omarchy-lock-password PAM policy. That selection is a remaining Omarchy
dependency to address in the later separation work; no PAM configuration
was changed and password authentication was not attempted by this check.

A private operator-armed scenario now waits for a manually requested lock.
It requires exactly one identified independent locker with locked=true and
secure=true before signalling only the main panel via pidfd. During recovery
it samples the same locker identity and secure state, verifies one stable
replacement panel, and compares compositor/other process and unit identities.
It exposes no unlock/password API and sends no signal to the locker. Its
read-only default refuses unavailable host prerequisites in the sandbox.
Three secure-state guard tests and six panel comparison/safety tests pass;
the actual secure-lock recovery and visual evidence remain pending.

The brief resource investigation also found substantial Blender memory use
and memory/I/O pressure in the operator snapshot. It does not establish a
panel regression; no Blender, audio, session or service action was performed.
The operator requested continuation of the acceptance list. Existing unlocked
recovery lifecycle evidence is accepted, with explicit visual confirmation
still separate. Clean-Arch work remains deferred.

## Lock status notification compatibility (2026-10-12)

A manual read-only observation confirmed that locker IPC was reachable and
reported secure=true while its forwarded locked property remained false. All
armed attempts refused before signalling the panel; secure-lock isolation is
still pending. Quickshell 0.3.1's WlSessionLock::setLocked/realizeLockTarget
acquires the lock without emitting lockStateChanged when its manager already
exists, leaving a dependent QML binding stale. See the pinned upstream
[source](https://github.com/quickshell-mirror/quickshell/blob/v0.3.1/src/wayland/session_lock.cpp#L106-L169).

The status IPC method now reads WlSessionLock's locked and secure getters
directly instead of the forwarded root bindings. The same narrow change was
installed with a private backup; authentication, unlock logic, lock requests,
night-filter behavior and services were preserved. A JavaScript boundary
regression check demonstrates live state despite stale forwarded bindings
and rejects stale positive state after unlock. Existing 60 session tests pass
with one sandbox socket skip; three secure-state guard tests also pass.
QML lint exits 255 without diagnostics for both the original backup and edited
installed component in this environment, so lint validation is unresolved.
A new manually requested lock under the read-only observer must confirm live
locked=true/secure=true before another panel-failure experiment is considered.
No secure-lock isolation success is claimed.


The operator's subsequent read-only manual-lock observation confirmed
locked=true and secure=true, exactly one independent locker, and PASS from
the original secure_locker identity/state checks. This confirms the IPC getter
compatibility repair on the host. No process signal was sent; panel recovery
under secure lock remains pending the separate operator-armed scenario.


The next armed operator attempt stopped before any signal, after obtaining a
secure locker, with a locker-identity mismatch. Investigation found the private
probe incorrectly treated PPID as part of the detached locker's identity. The
launch helper intentionally exits after secure confirmation; legitimate
reparenting must not be treated as a PID/start-time replacement. The private
probe now compares locker PID and start ticks before/after IPC and before any
signal, retaining UID/executable/exact-path/single-instance and locked/secure
checks. Main-panel compositor-parent checks remain strict. A regression test
accepts unchanged PID/start across reparenting; existing tests still refuse
changed PID/start and insecure state. Four locker guard tests and six panel
comparison/safety tests pass. No desktop or service change was made. The actual
secure-lock panel recovery is still pending; the stopped attempt proves none.


## Secure-lock panel recovery observed (2026-10-12)

The operator's repaired armed probe passed. Its private evidence confirms one
panel-only failure signal, the same locker PID/start identity with locked=true
and secure=true throughout the sampled recovery, one stable replacement panel,
and unchanged compositor, polkit, Elephant, boot and unit state/activation
identities. The saved evidence was independently checked against these claims.
No locker signal, password/unlock IPC, compositor restart or automatic fallback
was performed. This accepts the secure-lock isolation lifecycle scenario.

Operator visual confirmation remains separate: whether the desktop stayed
hidden until authentication and whether panel, windows, MRU and monitors worked
after normal unlock. The script's reminder is not evidence of those observations.
Clean-Arch testing and remaining Omarchy dependencies are still pending.


The operator subsequently confirmed that the desktop remained hidden before
password authentication and that everything worked after normal unlock. This
closes the visual acceptance for the secure-lock panel recovery scenario.
Music continued while locked; application suspension was not part of the lock
contract. No repeat panel-failure or secure-lock experiment is required for
this accepted result. This does not close remaining Omarchy dependencies,
clean-Arch testing, cold-boot acceptance or live rollback validation.

## Independent lock PAM selection applied (2026-10-13)

The installed `shoji-shell/lock/launch.py` was replaced as a single guarded
user-file change, with the previous exact bytes retained in a private backup.
The installed file's SHA256 and mode match the reviewed source (644). The
non-locking `--check` passed on the host: QML loaded, ext-session-lock-v1 was
available, and the selected service was the bundled private-runtime
`shoji-lock/pam/shoji-lock`, not `omarchy-lock-password`. No system PAM file,
SDDM entry, compositor, service or session was changed or restarted.

The operator subsequently reported that the requested manual lock check worked
correctly, covering the wrong-password refusal and correct-password unlock
requested in the handoff. This accepts password flow through the newly selected
`shoji-lock` policy on this host; it does not establish the remaining Stage 2
hotplug, repeated-request or sleep behavior. No panel-failure or password test
needs repeating without a new reason. The guarded one-file rollback is documented
in [the lock PAM cutover guide](lock-pam-cutover.md); the live rollback has not
been exercised.
