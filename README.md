# Keystone Terminal

Keystone Terminal is a standalone Home Manager product for Linux and macOS.
It installs terminal dependencies and generated runtime wiring, then manages
an editable Stow-based dotfiles checkout.

```nix
inputs.terminal.url = "git+ssh://forgejo@git.ncrmro.com:2222/ks.systems/terminal.git";
```

Import `terminal.homeModules.default`, apply `terminal.overlays.default`, and
set `keystone.terminal.enable = true`.

Enable the dotfiles integration:

```nix
keystone.terminal.dotfiles.enable = true;
```

That option is the complete first-boot action. When `repoPath` is absent,
Home Manager copies the release-pinned templates into a writable checkout,
initializes a local Git repository, and stows the selected packages. When
`repoPath` already exists, Home Manager does not add or overwrite files; it
only validates and restows the selected packages. Set
`keystone.terminal.dotfiles.bootstrap.enable = false` when an external
provisioner must supply the checkout.

`seed-dotfiles` remains available as an explicit maintenance tool. It
preserves existing files unless the caller passes `--force`; normal users do
not need to run it.

## Layered themes

`keystone.terminal.theme.catalogs` is an ordered list of `{ name, path }`
catalogs. Later catalogs override files from earlier catalogs. Selection
materializes a self-contained, generation-scoped theme below
`$XDG_STATE_HOME/keystone/themes/generations/`, validates the composed theme,
and atomically switches `current`. The compatibility link
`$XDG_CONFIG_HOME/themes/current` always follows that state. Catalogs MUST NOT
provide `.keystone-theme.json`; the selector reserves that path for generation
metadata.

```sh
keystone-theme-switch                 # human-readable sorted list
keystone-theme-switch --list --json   # machine-readable list and current flag
keystone-theme-switch --backgrounds --json # wallpapers in the current composed theme
keystone-theme-switch --background backgrounds/2-example.jpg
keystone-theme-switch --refresh       # recompose the current selection
keystone-theme-switch --gc            # audit non-current generation candidates
keystone-theme-switch tokyo-night
```

Every generation includes `.keystone-theme.json` with its theme name,
contributing catalogs, and selected background. Selecting a wallpaper changes
only that metadata and runs the same post-switch hook as a theme change. A
failing post-switch hook MUST restore the previous state and rerun its hook on
a best-effort basis. If the first activation fails, the selector removes the
new `current` link and its adapter links. A valid current generation remains the
rollback anchor even when its catalog theme has disappeared. Post-switch hooks
receive empty standard input from `/dev/null` so they cannot consume the
configured hook list. The selector validates every configured post-switch hook
executable before moving `current`.

Render hooks receive the selected theme name and a private staged generation
after catalog composition. Copied catalog files are owner-writable so renderers
can replace them without changing the source catalogs. They run sequentially in
configured `renderHooks` order, receive empty standard input from `/dev/null`,
and have their standard output forwarded to standard error as diagnostics.
Renderers MUST NOT create the selector-reserved `.keystone-theme.json` metadata
path or leave any symbolic link or multiply linked file in the staged
generation. The selector checks these boundaries after each renderer and before
starting the next one.
Validation and activation happen only after every renderer succeeds; a failure
removes the staged generation and preserves the active generation.

Successful activation promotes the hidden staging directory to a visible
generation. The selector retains successful generations and does not prune them
automatically; it removes every failed staged or activation generation. A
refresh or reconciliation whose composed content is identical to the current
generation, excluding selector metadata, keeps the current generation instead
of retaining a duplicate.
`keystone-theme-switch --gc` is a read-only audit that deterministically lists
visible, non-current candidate paths without changing the filesystem. Hidden
in-flight staging directories and visible generations paired with a
well-formed reservation whose writer PID still accepts signal 0 are never
candidates. Malformed, unreadable, and otherwise unknown reservations also
remain excluded conservatively. A valid reservation whose writer PID is
provably dead does not hide its visible, non-current generation. With no current
selection, all other visible generations are candidates; with a dangling
`current`, the audit refuses to guess and fails. It cannot prove that an
external consumer no longer references a candidate. After verifying that a
listed path is unreferenced, an operator MAY remove that exact path and its
paired dead-writer reservation manually. Removal remains an explicit operation:

```sh
keystone-theme-switch --gc
candidate=/exact/verified/generation-candidate
rm -rf -- "$candidate"
rm -f -- "$(dirname "$candidate")/.${candidate##*/}.reserve"
```

The shared `ks-stow-dotfiles --repo PATH --target HOME [--check] PACKAGE...`
command validates selected packages with Stow simulation before applying them.
It uses `--no-folding`, preserves existing files on conflicts, and never searches
home directories for stale links. `--check` is read-only. The configured
`keystone.terminal.dotfiles.checkPackage` exposes `keystone-check-dotfiles` for
system deployment; optional `dotfiles.source` compares selected packages against
a locked repository during this check. Activation continues using editable files.
A missing checkout is checked against the bootstrap template without creating it;
normal activation atomically initializes the checkout as before.

When deleting or renaming a source file, include an explicit migration for its
exact former destination. Remove it only if it is still a symlink into your
dotfiles repository. Do not recursively search `.config`, `.local/share`, or the
home directory. Existing folded Stow directory links should be explicitly
unstowed with the old package before migrating to the no-folding layout.

### Following system appearance

On Linux, new default selections follow GNOME's color-scheme setting during
the systemd graphical session. Default and light use Catppuccin Latte, dark
uses Tokyo Night. Without a graphical session the selector works offline
with the last selection or Tokyo Night. macOS keeps manual selection.

Run `keystone-theme-switch --system` to adopt this on an existing profile.
Older generations have no record of intent and remain manual. Selecting a
named theme pins it across desktop changes and activation. An explicit
`keystone.terminal.theme.name` disables the watcher by default. Set
`keystone.terminal.theme.followSystem` explicitly to override that policy.

The watcher updates the same shared generation as manual switches, including
any desktop adapters. Programs may need a reload or restart to reread it.
A compositor must publish changes to GNOME's GSettings key for this to work.
Existing Stow files and application-specific overrides remain yours.
