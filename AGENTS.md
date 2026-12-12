# ks.systems/terminal — Editing Guide

This repository owns the standalone Keystone terminal product for Linux and
macOS.

Nix MUST own packages, services, accounts, credentials, executable adapters,
generated runtime fragments, and theme selection. Stow MUST own editable
shell, editor, multiplexer, monitor, Git, SSH, and theme files.

`templates/` is a user-agnostic starter set. Home Manager MUST atomically
bootstrap a missing checkout, initialize it as a local Git repository, and
stow the selected packages. It MUST NOT seed or overwrite an existing
checkout. Nix MUST NOT link an editable file from the store. The explicit
`seed-dotfiles` maintenance command MUST preserve an existing file unless the
caller passes `--force`.

Every theme MUST provide `zellij.kdl`, `helix.toml`, `btop.theme`, and
`lazygit.yml`. Desktop products MAY append required paths and post-switch
hooks. They MUST NOT replace the terminal selector or redeclare
`keystone.terminal.theme.name`.

The public module is `homeModules.default`. Keep it file-backed so repeated
imports deduplicate. The overlay namespace is `pkgs.keystone-terminal`.

Run:

```sh
nix flake check --all-systems --no-build
nix flake check
```

`nix flake check` is the lint CI runs: evaluation, formatting, and checks that
build in seconds. Keep it that way. A test that compiles from source or builds
a whole Home Manager generation is a `test-*` package instead, which
`nix flake check` evaluates but never builds. Run those by hand when you touch
what they cover:

```sh
nix build .#buildTests.home-standalone   # the full default Home Manager generation
nix build .#buildTests.terminal-mail     # himalaya reads the generated mail config
```

CI (`.forgejo/workflows/validate.yaml`) also runs these, each as its own job:

```sh
git grep -lE '^#!.*[/ ](ba)?sh( |$)' | xargs nix shell --inputs-from . nixpkgs#shellcheck --command shellcheck
bash tests/theme-selector-smoke.sh
```

## Issue, review and release workflow

Use the repository Agent workflow and shared ncrmro/agents skills. Keep bug and feature reports in Forgejo issues, reference the issue in the PR, and verify the exact head before requesting independent review. Application changes may squash-merge after required checks and reviews. Policy and workflow files require the human CODEOWNER.

The release-please--main PR is human-only: never merge it, even after approval. A human merge publishes its version; ordinary main commits refresh the same proposal. See docs/software-factory.md.

## Change records

Every change except a generated release proposal includes `docs/changelog/YYYY-MM-DDTHHMMSSZ-<slug>.md` (UTC). Release notes are generated separately from conventional commits by the release-please-style workflow. Never overwrite authored change records to generate release notes.
