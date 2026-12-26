# Lock PAM cutover: source preparation and guarded host application

Host status: the guarded one-file application and non-locking `--check` passed
on 2026-10-13. The selected policy was the bundled private-runtime
`shoji-lock/pam/shoji-lock`. On 2026-10-14 the operator confirmed the requested
manual wrong/correct password check worked correctly. Live rollback remains
unverified. The application block below is retained as the reviewed recipe;
its old-hash guard now refuses a second application to the installed file.

The locker launcher now selects only `shoji-lock`: `/etc/pam.d/shoji-lock` if
present, otherwise the bundled policy in a private runtime directory. On the
current host, `/etc/pam.d/shoji-lock` is absent and both required system
policies exist. The bundled policy includes `system-auth` for password checks
and rate limiting, and `system-local-login` for account checks. The installed
`omarchy-lock-password` policy is left untouched. No PAM or `/etc` write is
needed for this cutover.

The source checkout and `~/.config` are separate. As observed on 2026-10-13,
the installed launcher is a regular user-owned mode-644 file with SHA256
`03ff2e201776722c661f67734d4bbc08820927772a804b6f7be806430dbb5665`.
That is the old source. The reviewed new launcher has SHA256
`cfe8cabe4473598cebe11657a7d56ef0c406c07e5679940471899ce85c0276de`.
Recheck these exact bytes before applying; later edits should stop the recipe.

Run from the `independent-session` worktree as the desktop user, while the
screen is unlocked. These commands back up exactly one installed file in a
private directory, then replace it by a same-directory rename. Save the printed
backup path. They do not restart a service or request a lock.

```bash
(
set -e
src="$PWD/dotfiles/config/shoji-shell/lock/launch.py"
dst="$HOME/.config/shoji-shell/lock/launch.py"
old=03ff2e201776722c661f67734d4bbc08820927772a804b6f7be806430dbb5665
new=cfe8cabe4473598cebe11657a7d56ef0c406c07e5679940471899ce85c0276de
test -f "$src" && test ! -L "$src" && test -f "$dst" && test ! -L "$dst"
test "$(sha256sum "$src" | cut -d' ' -f1)" = "$new"
test "$(sha256sum "$dst" | cut -d' ' -f1)" = "$old"
test "$(stat -c '%u:%a' "$dst")" = "$(id -u):644"
state="$HOME/.local/state/tab-stack"
install -d -m 700 "$state"
backup=$(mktemp -d "$state/lock-pam.XXXXXXXX")
cp -p -- "$dst" "$backup/launch.py"
test "$(sha256sum "$backup/launch.py" | cut -d' ' -f1)" = "$old"
tmp=$(mktemp "$HOME/.config/shoji-shell/lock/.launch.py.XXXXXXXX")
install -m 644 -T -- "$src" "$tmp"
mv -T -- "$tmp" "$dst"
test "$(sha256sum "$dst" | cut -d' ' -f1)" = "$new"
printf 'Backup: %s\n' "$backup"
python3 "$dst" --check
)
```

`--check` loads the QML and checks the lock protocol without authenticating or
locking. On this host it should report the private `.../shoji-lock/pam/shoji-lock`
policy. This does not prove a password can unlock the session. After confirming
a working TTY recovery path, a separate manually requested lock can verify that
a wrong password keeps the desktop covered and the correct password unlocks it.
There is no need to repeat the accepted panel-failure test. If the check fails,
restore the old launcher before the next lock attempt.

For rollback, first make sure no lock is active. Set `backup` to the exact
printed directory. The checks refuse a later edit or an altered backup. This
restores only the launcher; the Omarchy policy has not been removed.

```bash
(
set -e
dst="$HOME/.config/shoji-shell/lock/launch.py"
backup=/absolute/path/printed/above
old=03ff2e201776722c661f67734d4bbc08820927772a804b6f7be806430dbb5665
new=cfe8cabe4473598cebe11657a7d56ef0c406c07e5679940471899ce85c0276de
test -f "$dst" && test ! -L "$dst"
test -f "$backup/launch.py" && test ! -L "$backup/launch.py"
test "$(sha256sum "$dst" | cut -d' ' -f1)" = "$new"
test "$(sha256sum "$backup/launch.py" | cut -d' ' -f1)" = "$old"
tmp=$(mktemp "$HOME/.config/shoji-shell/lock/.launch.py.XXXXXXXX")
install -m 644 -T -- "$backup/launch.py" "$tmp"
mv -T -- "$tmp" "$dst"
test "$(sha256sum "$dst" | cut -d' ' -f1)" = "$old"
)
```

Source tests establish policy selection and private policy construction. The
host `--check` establishes QML/protocol loading and policy selection; the
operator's manual lock check adds password-flow acceptance on this host. Live
rollback remains pending until separately observed.
