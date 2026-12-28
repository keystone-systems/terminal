# 2026-12-28: Export multi-user `lib.mkHome` and airgap `shared-home-closure`

- Added `lib.mkHome` to `flake.nix` so out-of-band Home Manager reconcilers (`ks-home-apply@<user>.service`) can evaluate a standalone `ks/terminal` generation for any arbitrary `username`, `homeDirectory`, and `stateVersion` without hardcoding usernames into the flake.
- Added `legacyPackages.<system>.shared-home-closure` linking `home-manager`, `dotfile-templates`, and each username-independent shared package output directly via `pkgs.linkFarm` for airgap/ISO store prebaking.
- Added `checks.x86_64-linux.mk-home-multi-user` asserting multi-user binding and >=80% username-independent package sharing (scoped to `x86_64-linux` so `nix flake check --all-systems --no-build` avoids cross-arch IFD).
