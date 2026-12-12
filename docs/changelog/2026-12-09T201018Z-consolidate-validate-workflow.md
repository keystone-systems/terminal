# Validation is `nix flake check` plus parallel script jobs

CI has three workflows: `validate.yaml`, `agent.yaml` and `release.yaml`.
`validate.yaml` (workflow name `Validate`, previously `Verify Terminal` in
`validate.yml`) runs three jobs in parallel: `flake-check`, `shellcheck` and
`theme-selector-smoke`. Branch protection must require the new check names in
place of `Verify Terminal / verify (pull_request)`.

CI did not run `nix flake check` before. To keep it a fast lint:

- `checks.x86_64-linux.home-standalone` and `checks.x86_64-linux.terminal-mail`
  are now `buildTests.home-standalone` and
  `buildTests.terminal-mail`. They build Rust tools from source
  and a whole Home Manager generation. `nix flake check` still evaluates them;
  build them by hand with `nix build .#test-<name>`. The repository has no VM
  tests.
- A new `formatting` check runs `nixfmt --check` over every Nix file.

`tests/native-ci.sh` is replaced:

- Its selector run against the shipped catalog is `tests/theme-selector-smoke.sh`,
  run by the `theme-selector-smoke` job.
- Its loop over each theme's four required files is dropped; the `theme-contract`
  check already asserts the same files.
- Its `--help` run of the unpackaged zide scripts is dropped; the zide package's
  install check runs the same four commands and the `terminal-zide` check builds
  that package.
