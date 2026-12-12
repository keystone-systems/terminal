{
  crane,
  himalaya,
  calendula,
  cardamum,
  comodoro,
  llm-agents,
}:
final: prev:
let
  system = final.stdenv.hostPlatform.system;
  craneLib = crane.mkLib final;
  withCalendarTaskLibraries =
    name: package:
    package.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [
        final.libgit2
        final.sqlite
      ];
      preBuild =
        (old.preBuild or "")
        + final.lib.optionalString final.stdenv.buildPlatform.isLinux ''
          export LD_LIBRARY_PATH="${
            final.lib.makeLibraryPath [
              final.buildPackages.libgit2
              final.buildPackages.sqlite
            ]
          }:''${LD_LIBRARY_PATH:-}"
        '';
      nativeBuildInputs =
        (old.nativeBuildInputs or [ ])
        ++ final.lib.optional final.stdenv.hostPlatform.isLinux final.buildPackages.patchelf;
      postFixup =
        (old.postFixup or "")
        + final.lib.optionalString final.stdenv.hostPlatform.isLinux ''
          patchelf --add-rpath "${final.lib.makeLibraryPath [ final.sqlite ]}" "$out/bin/${name}"
        '';
    });
  pim = {
    himalaya = himalaya.packages.${system}.default;
    calendula = withCalendarTaskLibraries "calendula" calendula.packages.${system}.default;
    cardamum = withCalendarTaskLibraries "cardamum" cardamum.packages.${system}.default;
    comodoro = comodoro.packages.${system}.default;
  };
in
{
  keystone-terminal = {
    inherit (pim) himalaya calendula cardamum;

    htop = prev.htop.overrideAttrs (old: {
      # Apply the backport only to releases that write history beside the resolved htoprc.
      patches =
        (old.patches or [ ])
        ++
          final.lib.optional
            (final.lib.versionAtLeast old.version "3.5.0" && final.lib.versionOlder old.version "3.5.4")
            (
              final.fetchpatch {
                url = "https://github.com/htop-dev/htop/commit/0ddbd1b02a0a4efd0a69795f60fe15116acdde9f.patch";
                hash = "sha256-3ki4ittRvioguqW2T6sdfXI2THDE9DtCB1boSzPIshM=";
              }
            );
    });

    dotfile-templates = final.runCommand "keystone-terminal-dotfile-templates" { } ''
      cp -r ${../templates}/. $out
    '';

    comodoro =
      if final.stdenv.isLinux then
        pim.comodoro.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.makeWrapper ];
          buildInputs = (old.buildInputs or [ ]) ++ [
            final.dbus
            final.libgit2
          ];
          preBuild = (old.preBuild or "") + ''
            export LD_LIBRARY_PATH="${
              final.lib.makeLibraryPath [ final.buildPackages.libgit2 ]
            }:''${LD_LIBRARY_PATH:-}"
          '';
          preInstall = (old.preInstall or "") + ''
            export LD_LIBRARY_PATH="${final.lib.makeLibraryPath [ final.dbus ]}:''${LD_LIBRARY_PATH:-}"
          '';
          postInstall = (old.postInstall or "") + ''
            wrapProgram $out/bin/comodoro --prefix LD_LIBRARY_PATH : "${
              final.lib.makeLibraryPath [ final.dbus ]
            }"
          '';
        })
      else
        pim.comodoro;

    claude-code = llm-agents.packages.${system}.claude-code;
    gemini-cli = llm-agents.packages.${system}.gemini-cli;
    codex = llm-agents.packages.${system}.codex;
    opencode = llm-agents.packages.${system}.opencode;

    cfait = final.callPackage ../packages/cfait { inherit craneLib; };
    forgejo-cli-ex = final.callPackage ../packages/forgejo-cli-ex { inherit craneLib; };
    forgejo-project = final.callPackage ../packages/forgejo-project { };
    stow-dotfiles = final.callPackage ../packages/stow-dotfiles { };
    theme-selector = final.callPackage ../packages/theme-selector.nix { };
    zesh = final.callPackage ../packages/zesh { inherit craneLib; };
    zide = final.callPackage ../packages/zide { };
  };
}
