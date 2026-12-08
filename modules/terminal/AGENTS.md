# Terminal Module — Editing Guide (`modules/terminal/`)

This guide covers conventions for editing the terminal module. For the full user-facing
reference, see `docs/terminal.md`.

**Key constraint**: Terminal and desktop modules are **home-manager based**, not NixOS
system modules. Changes only require `ks build` (fast, no sudo) unless they touch
NixOS-level options.

## Shell (`shell.nix`)

Zsh + oh-my-zsh (robbyrussell), starship, zoxide, direnv+nix-direnv, zellij.

Shell aliases and zellij keybinds are defined here. When adding keybinds, check for
conflicts with Claude Code (`Ctrl+G`) and lazygit (`Ctrl+O`) — those are unbound
intentionally.

## Editor (`editor.nix`)

Helix with custom keybindings and 25+ language servers. Key bindings:

- `Return` → `:write`, `F6` → markdown preview, `F7` → toggle soft wrap

When adding a new LSP, add both the package and the language config. `harper-ls`
applies to 20+ languages for grammar/prose checking — do not add it again per-language.

## Git (`git.nix` via `terminal/default.nix`)

SSH signing is on by default (`gpg.format = "ssh"`, signing key `~/.ssh/id_ed25519`).
`push.autoSetupRemote = true` and `submodule.recurse = true` are always set.

`keystone.terminal.git.enable` is optional. When it is true, the consumer MUST
set `keystone.terminal.git.userName` and `keystone.terminal.git.userEmail`.
Git and Lazygit configuration MUST remain in the editable Stow packages.

## AI Tools (`ai.nix`)

The terminal only offers to install AI tools. It MUST NOT write their
configuration, instruction files, skills, MCP servers or sandboxes.

- `keystone.terminal.ai.enable` installs the coding CLIs: Claude Code, Codex,
  Gemini CLI and OpenCode, all from the `llm-agents` flake. Each has its own
  `keystone.terminal.ai.<tool>.enable` toggle.
- The vendor desktop apps (ChatGPT, Claude) belong to `ks.systems/desktop`
  as `keystone.desktop.ai`. Each follows its CLI toggle here by default, so
  renaming or removing a toggle is a breaking change for the desktop.

### llm-agents input strategy

Keystone keeps `llm-agents` at nightly-latest. Consumer flakes choose one of two patterns:

**Contributor / nightly-latest** — follow keystone's pin so relocking keystone bumps the CLIs automatically:
```nix
llm-agents.follows = "keystone/llm-agents";
```

**Stable consumer** — declare an independent pin and override keystone's input. Bump manually with `nix flake update llm-agents`:
```nix
llm-agents = {
  url = "github:numtide/llm-agents.nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
keystone.inputs.llm-agents.follows = "llm-agents";
```

## Mail (`mail.nix`)

**CRITICAL**: The `login` field is the Stalwart **account name** (e.g., `"ncrmro"`),
NOT the email address. Using the email as login causes auth failures.

**Folder mappings** (Stalwart defaults):

| Himalaya | Stalwart      |
| -------- | ------------- |
| Sent     | Sent Items    |
| Drafts   | Drafts        |
| Trash    | Deleted Items |

## Age-YubiKey (`age-yubikey.nix`)

Writes `~/.age/yubikey-identity.txt` from configured YubiKey identities and
exports `AGE_IDENTITIES_FILE`. Secrets are edited with `ks secrets edit` and
re-encrypted with `ks secrets rekey`; recipient generation lives in
`ks secrets sync`.

## SSH Auto-Load (`ssh-auto-load.nix`)

Systemd user service that loads SSH keys at login. **Security**: SSH private keys are
host-bound and never stored in the secrets repo — only passphrases are managed
as sops secrets (`{username}-ssh-passphrase`). Service polls for `SSH_AUTH_SOCK` with 5s timeout.

## Development Mode vs Locked Mode (`development` + `repos` in `terminal/default.nix`)

**Development mode** (`development = true` with repos registered): Repo-backed
shell entrypoints in the user path are linked from the checkout.

**Locked mode** (default): Files are immutable Nix store copies. Rebuild required.

```nix
# In nixos-config, enable development mode:
keystone.development = true;
# repos are auto-populated from flake inputs via keystone.repos
```

The `development` boolean and `repos` attrset are bridged from NixOS-level
`keystone.development` and `keystone.repos` by `users.nix`. Terminal modules
look up local checkout paths via `repos` entries by `flakeInput` name.

New file-generating modules MUST use `config.lib.file.mkOutOfStoreSymlink` when
development mode is active, falling back to Nix store `source` otherwise. New
user-facing repo `.sh` commands SHOULD use the same development-mode path
switching instead of always packaging an immutable store copy.

## Tasks / Calendar / Contacts / Timer

These modules (`tasks.nix`, `calendar.nix`, `contacts.nix`, `timer.nix`) all follow the
same credential inheritance pattern — they read from `keystone.terminal.mail` options
rather than requiring separate config. `cfait` (tasks) uses a wrapper script to resolve
the password command at launch since it only supports plaintext passwords in config.
