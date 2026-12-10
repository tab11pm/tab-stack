# tab-stack

This repository is `tab11pm/tab-stack`, the user's desktop and AI tooling stack.
The local checkout is separate from the installed desktop configuration. The
upstream project is `howdeploy/kisa-stack`; retain its provenance, copyright and
licenses, but use `tab-stack` for current project branding, descriptions,
documentation, clone commands and source references.

Read `dotfiles/AGENTS.md` before changing desktop publication source. A request
to add or change a desktop feature includes applying the relevant changes to the
installed configuration under `${XDG_CONFIG_HOME:-$HOME/.config}` and verifying
that the running desktop shows the result. If the user specifies repository-only
or installed-only work, follow that scope. Apply only the relevant changes in
each location and preserve local settings. Do not publish credentials,
integration settings, wallpapers, runtime state or backups.
