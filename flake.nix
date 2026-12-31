{
  description = "Standalone Keystone Home Manager terminal environment and Stow starter templates";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    crane.url = "github:ipetkov/crane/756d6d07c3818ea95d1e2cdac63fa7d02fe3e61b";
    calendula = {
      url = "github:pimalaya/calendula";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    cardamum = {
      url = "github:pimalaya/cardamum";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.fenix.follows = "calendula/fenix";
      inputs.pimalaya.follows = "calendula/pimalaya";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      crane,
      calendula,
      cardamum,
      ...
    }:
    let
      lib = nixpkgs.lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = lib.genAttrs systems;
      themeDirectory = builtins.readDir ./templates/themes/.config/themes;
      themeNames = builtins.attrNames (lib.filterAttrs (_: type: type == "directory") themeDirectory);
      manifestFrom =
        root:
        map (file: {
          path = lib.removePrefix "${toString root}/" (toString file);
          executable = lib.hasInfix "/.local/bin/" (toString file);
        }) (lib.filesystem.listFilesRecursive root);
      manifest = manifestFrom ./templates;
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };
      mkHome =
        {
          system ? "x86_64-linux",
          username,
          homeDirectory ? null,
          stateVersion ? "25.05",
          extraModules ? [ ],
          pkgs ? pkgsFor system,
        }:
        let
          resolvedHomeDir =
            if homeDirectory != null then
              homeDirectory
            else if pkgs.stdenv.isDarwin then
              "/Users/${username}"
            else
              "/home/${username}";
        in
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            self.homeModules.default
            {
              home.username = lib.mkDefault username;
              home.homeDirectory = lib.mkDefault resolvedHomeDir;
              home.stateVersion = lib.mkDefault stateVersion;
              programs.home-manager.enable = lib.mkDefault true;
              keystone.terminal = {
                enable = lib.mkDefault true;
                ai.enable = lib.mkDefault false;
                git.enable = lib.mkDefault false;
              };
            }
          ]
          ++ extraModules;
        };
      homeFor =
        pkgs:
        mkHome {
          inherit pkgs;
          username = "terminal-test";
          stateVersion = "24.11";
        };
    in
    {
      homeModules.default = ./modules/default.nix;

      overlays.default = import ./overlays/default.nix {
        inherit
          crane
          calendula
          cardamum
          ;
      };

      lib = {
        inherit mkHome;
        dotfiles.manifest = manifest;
        dotfiles.manifestFrom = manifestFrom;
        inherit themeNames;
        templatesPath = ./templates;
        sharedModules = {
          experimental = ./modules/shared/experimental.nix;
          repos = ./modules/shared/repos.nix;
          update = ./modules/shared/update.nix;
          password-managers = ./modules/shared/password-managers.nix;
          system-flake = ./modules/shared/system-flake.nix;
          dev-script-link = ./modules/shared/dev-script-link.nix;
        };
      };

      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
        in
        {
          stow-dotfiles = pkgs.keystone-terminal.stow-dotfiles;
          dotfile-templates = pkgs.keystone-terminal.dotfile-templates;
          seed-dotfiles = pkgs.writeShellApplication {
            name = "seed-dotfiles";
            runtimeInputs = [
              pkgs.coreutils
              pkgs.findutils
            ];
            text = ''
              usage() {
                echo "Usage: seed-dotfiles [--force] <dotfiles-packages-dir>" >&2
              }

              force=0
              target=""
              for arg in "$@"; do
                case "$arg" in
                  --force) force=1 ;;
                  -h|--help) usage; exit 0 ;;
                  *) target="$arg" ;;
                esac
              done
              if [ -z "$target" ]; then usage; exit 2; fi

              mkdir -p "$target"
              cd ${pkgs.keystone-terminal.dotfile-templates}
              find . -type f -print0 | while IFS= read -r -d "" source; do
                relative="''${source#./}"
                destination="$target/$relative"
                if [ -e "$destination" ] && [ "$force" -ne 1 ]; then
                  echo "skip (exists): $relative"
                  continue
                fi
                mode=0644
                if [ -x "$source" ]; then mode=0755; fi
                install -D -m "$mode" "$source" "$destination"
                echo "seeded: $relative"
              done
            '';
          };
        }
      );

      # Tests and airgap prebake closures that build large store paths.
      # `nix flake check` never builds them; run one with
      # `nix build .#buildTests.<name>` or `nix build .#shared-home-closure`.
      legacyPackages = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          sampleA = mkHome {
            inherit system pkgs;
            username = "keystone-prebake-a";
          };
          sampleB = mkHome {
            inherit system pkgs;
            username = "keystone-prebake-b";
          };
          drvKey = p: builtins.unsafeDiscardStringContext p.drvPath;
          bDrvs = builtins.listToAttrs (
            map (p: {
              name = drvKey p;
              value = true;
            }) sampleB.config.home.packages
          );
          sharedPackages = builtins.filter (
            p: builtins.hasAttr (drvKey p) bDrvs
          ) sampleA.config.home.packages;
        in
        {
          shared-home-closure = pkgs.linkFarm "keystone-terminal-shared-home-closure" (
            [
              {
                name = "home-manager";
                path = home-manager.packages.${system}.home-manager;
              }
              {
                name = "dotfile-templates";
                path = pkgs.keystone-terminal.dotfile-templates;
              }
            ]
            ++ lib.imap0 (i: p: {
              name = "packages/${toString i}-${lib.getName p}";
              path = p;
            }) sharedPackages
          );
        }
        // lib.optionalAttrs (system == "x86_64-linux") {
          buildTests = {
            home-standalone = (homeFor pkgs).activationPackage;
            terminal-mail = import ./tests/module/terminal-mail.nix {
              inherit pkgs self home-manager;
            };
          };
        }
      );

      checks = forAllSystems (
        system:
        let
          pkgs = pkgsFor system;
          home = homeFor pkgs;
          selector = pkgs.keystone-terminal.theme-selector;
          wrapperRenderHook = pkgs.writeShellApplication {
            name = "keystone-theme-render";
            text = ''
              printf '%s\n' "$1" > "$2/wrapper-rendered"
            '';
          };
          wrapperPostSwitchHook = pkgs.writeShellApplication {
            name = "keystone-theme-hook";
            text = ''
              test -f "$2/wrapper-rendered"
            '';
          };
          # The test opens its build temporary directory on descriptor 9.
          wrapperHomeDirectory = "/proc/self/fd/9/terminal-theme-wrapper";
          wrapperHome = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            modules = [
              self.homeModules.default
              {
                home.username = "theme-wrapper-test";
                home.homeDirectory = wrapperHomeDirectory;
                home.stateVersion = "24.11";
                keystone.terminal = {
                  enable = true;
                  ai.enable = false;
                  git.enable = false;
                  theme = {
                    postSwitchHooks = [ wrapperPostSwitchHook ];
                    renderHooks = [ wrapperRenderHook ];
                    requiredPaths = [ "wrapper-rendered" ];
                  };
                };
              }
            ];
          };
          themeSwitch = lib.findFirst (
            package: lib.getName package == "keystone-theme-switch"
          ) (throw "keystone-theme-switch is missing from home.packages") wrapperHome.config.home.packages;
          themeActivation = pkgs.writeText "terminal-theme-activation" (
            wrapperHome.config.home.activation.keystoneTerminalTheme.data
          );
        in
        {
          formatting =
            pkgs.runCommand "terminal-formatting" { nativeBuildInputs = [ self.formatter.${system} ]; }
              ''
                find ${self} -name '*.nix' -exec nixfmt --check {} +
                touch $out
              '';
          flake-lock-hygiene =
            let
              lock = builtins.fromJSON (builtins.readFile ./flake.lock);
              nodes = builtins.attrValues lock.nodes;
              countRepo =
                repo: builtins.length (builtins.filter (n: (n.original.repo or n.locked.repo or "") == repo) nodes);
              nixpkgsCount = countRepo "nixpkgs";
              fenixCount = countRepo "fenix";
              craneCount = countRepo "crane";
              hmCount = countRepo "home-manager";
            in
            assert lib.assertMsg (
              nixpkgsCount == 1
            ) "flake.lock must contain exactly 1 nixpkgs node (found ${toString nixpkgsCount})";
            assert lib.assertMsg (
              hmCount <= 1
            ) "flake.lock must contain at most 1 home-manager node (found ${toString hmCount})";
            assert lib.assertMsg (
              craneCount <= 1
            ) "flake.lock must contain at most 1 crane node (found ${toString craneCount})";
            assert lib.assertMsg (
              fenixCount <= 1
            ) "flake.lock must contain at most 1 fenix node (found ${toString fenixCount})";
            pkgs.runCommand "terminal-flake-lock-hygiene" { } ''
              touch $out
            '';
          stow-dotfiles = import ./tests/stow-dotfiles.nix { inherit pkgs; };
          terminal-hardware-key = import ./tests/module/hardware-key.nix {
            inherit pkgs home-manager;
          };
          theme-contract = pkgs.runCommand "terminal-theme-contract" { } ''
            for theme in ${lib.concatStringsSep " " themeNames}; do
              root=${./templates/themes/.config/themes}/"$theme"
              for path in ${
                lib.concatStringsSep " " (
                  home.config.keystone.terminal.theme.requiredPaths
                  ++ map (adapter: adapter.source) home.config.keystone.terminal.theme.adapters
                )
              }; do
                [ "$path" = . ] && continue
                test -s "$root/$path" || { echo "$theme lacks $path" >&2; exit 1; }
              done
            done
            touch $out
          '';
        }
        // lib.optionalAttrs pkgs.stdenv.isLinux {
          theme-selector =
            assert wrapperHome.config.home.homeDirectory == wrapperHomeDirectory;
            import ./tests/theme-selector.nix {
              inherit
                pkgs
                selector
                themeSwitch
                themeActivation
                wrapperHomeDirectory
                wrapperPostSwitchHook
                wrapperRenderHook
                ;
              wrapperCatalog = (lib.head wrapperHome.config.keystone.terminal.theme.catalogs).path;
              inherit (home.config.keystone.terminal.theme) adapters requiredPaths;
              configHome = home.config.xdg.configHome;
            };
        }
        // lib.optionalAttrs (system == "x86_64-linux") {
          mk-home-multi-user =
            let
              alice = mkHome {
                inherit system pkgs;
                username = "alice";
              };
              bob = mkHome {
                inherit system pkgs;
                username = "bob";
              };
              drvKey = p: builtins.unsafeDiscardStringContext p.drvPath;
              bDrvs = builtins.listToAttrs (
                map (p: {
                  name = drvKey p;
                  value = true;
                }) bob.config.home.packages
              );
              sharedCount = builtins.length (
                builtins.filter (p: builtins.hasAttr (drvKey p) bDrvs) alice.config.home.packages
              );
              totalCount = builtins.length alice.config.home.packages;
            in
            assert lib.assertMsg (
              alice.config.home.username == "alice" && alice.config.home.homeDirectory == "/home/alice"
            ) "mkHome must bind alice's username and homeDirectory";
            assert lib.assertMsg (
              bob.config.home.username == "bob" && bob.config.home.homeDirectory == "/home/bob"
            ) "mkHome must bind bob's username and homeDirectory";
            assert lib.assertMsg (totalCount > 0 && sharedCount * 10 >= totalCount * 8)
              "at least 80% of terminal home.packages must be shared username-independently (got ${toString sharedCount}/${toString totalCount})";
            pkgs.runCommand "terminal-mk-home-multi-user" { } ''
              touch $out
            '';
          dotfiles-bootstrap = import ./tests/module/dotfiles.nix { inherit pkgs home-manager self; };
          terminal-zide = import ./tests/module/terminal-zide.nix {
            inherit
              pkgs
              lib
              self
              home-manager
              ;
          };
        }
      );

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
