{
  config,
  options,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf mkOption types;
  cfg = config.keystone.terminal;
  themeCfg = cfg.theme;
  requiredPaths = lib.concatStringsSep ":" themeCfg.requiredPaths;
  adapters = lib.concatMapStringsSep "\n" (
    adapter: "${adapter.source}\t${adapter.target}"
  ) themeCfg.adapters;
  catalogs = lib.concatMapStringsSep "\n" (
    catalog: "${catalog.name}\t${catalog.path}"
  ) themeCfg.catalogs;
  hooks = lib.concatMapStringsSep "\n" (hook: "${hook}") themeCfg.postSwitchHooks;
  renderHooks = lib.concatMapStringsSep "\n" (hook: "${hook}") themeCfg.renderHooks;
  selector = pkgs.keystone-terminal.theme-selector;
  followSystem = pkgs.stdenv.isLinux && themeCfg.followSystem;
  scheme = pkgs.writeShellApplication {
    name = "keystone-system-theme";
    runtimeInputs = [ pkgs.glib ];
    text = ''
      export GSETTINGS_SCHEMA_DIR="${pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas}"
      case "$(gsettings get org.gnome.desktop.interface color-scheme)" in
        "'prefer-dark'") echo tokyo-night ;;
        "'default'"|"'prefer-light'") echo catppuccin-latte ;;
        *) exit 1 ;;
      esac
    '';
  };
  appearance = pkgs.writeShellApplication {
    name = "keystone-theme-appearance";
    runtimeInputs = [ pkgs.glib ];
    text = ''
      export GSETTINGS_SCHEMA_DIR="${pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas}"
      apply_scheme() {
        local theme
        theme="$(${lib.getExe scheme})" || return 0
        ${lib.getExe switch} --sync "$theme"
      }
      apply_scheme
      gsettings monitor org.gnome.desktop.interface color-scheme |
        while IFS= read -r _; do apply_scheme; done
    '';
  };
  switch = pkgs.writeShellApplication {
    name = "keystone-theme-switch";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      export KEYSTONE_STATE_HOME="${config.xdg.stateHome}"
      export KEYSTONE_THEME_CATALOGS="${catalogs}"
      export KEYSTONE_THEME_REQUIRED_PATHS="${requiredPaths}"
      export KEYSTONE_THEME_ADAPTERS="${adapters}"
      export KEYSTONE_THEME_HOOKS="${hooks}"
      export KEYSTONE_THEME_RENDER_HOOKS="${renderHooks}"

      case "$#:$*" in
        "0:")
          echo "Available themes:"
          ${selector}/bin/keystone-theme-selector list-json \
            | jq -r '.themes[] | "  \(.name)" + (if .current then " *" else "" end)'
          ;;
        "2:--list --json") ${selector}/bin/keystone-theme-selector list-json ;;
        "1:--system")
          ${
            if followSystem then
              ''
                theme="$(${lib.getExe scheme})"
                ${selector}/bin/keystone-theme-selector follow "$theme"
              ''
            else
              ''
                echo "System appearance following is disabled" >&2
                exit 1
              ''
          }
          ;;
        "2:--sync "*) ${selector}/bin/keystone-theme-selector sync "$2" ;;
        "1:--current") ${selector}/bin/keystone-theme-selector current ;;
        "1:--refresh") ${selector}/bin/keystone-theme-selector refresh ;;
        "1:--gc") ${selector}/bin/keystone-theme-selector gc ;;
        1:*)
          ${selector}/bin/keystone-theme-selector select "$1"
          echo "Switched to theme: $1"
          ;;
        "2:--backgrounds --json") ${selector}/bin/keystone-theme-selector backgrounds-json ;;
        "2:--background "*) ${selector}/bin/keystone-theme-selector select-background "$2" ;;
        *) echo "Usage: keystone-theme-switch [--system|--list --json|--backgrounds --json|--background PATH|--current|--refresh|--gc|<theme-name>]" >&2; exit 2 ;;
      esac
    '';
  };
in
{
  options.keystone.terminal.theme = {
    followSystem = mkOption {
      type = types.bool;
      default = options.keystone.terminal.theme.name.highestPrio == (lib.mkOptionDefault null).priority;
      description = "Follow graphical Linux appearance for new selections unless a default theme was explicitly configured.";
    };
    name = mkOption {
      type = types.str;
      default = "tokyo-night";
      description = "Default theme. Activation preserves another valid runtime selection.";
    };
    requiredPaths = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Validation-only paths that every selectable theme MUST provide.";
    };
    adapters = mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            source = mkOption { type = types.str; };
            target = mkOption { type = types.str; };
          };
        }
      );
      default = [ ];
      description = "Theme-generation sources and the adapter links that consume them.";
    };
    catalogs = mkOption {
      type = types.listOf (
        types.submodule {
          options = {
            name = mkOption { type = types.str; };
            path = mkOption { type = types.path; };
          };
        }
      );
      default = [
        {
          name = "terminal";
          path = ../../templates/themes/.config/themes;
        }
      ];
      description = "Ordered low-to-high-precedence theme catalogs.";
    };
    postSwitchHooks = mkOption {
      type = types.listOf types.package;
      default = [ ];
      description = "Packages that provide bin/keystone-theme-hook, run with empty standard input.";
    };
    renderHooks = mkOption {
      type = types.listOf types.package;
      default = [ ];
      description = "Packages providing bin/keystone-theme-render, run sequentially in list order against owner-writable staged generations before validation and activation. Renderers receive /dev/null as standard input, have standard output forwarded to standard error, and must not create .keystone-theme.json, symbolic links, or multiply linked files.";
    };
  };

  config = mkIf cfg.enable {
    keystone.terminal.theme.adapters = lib.mkBefore [
      {
        source = "zellij.kdl";
        target = "${config.xdg.configHome}/zellij/themes/current.kdl";
      }
      {
        source = "helix.toml";
        target = "${config.xdg.configHome}/helix/themes/current.toml";
      }
      {
        source = "btop.theme";
        target = "${config.xdg.configHome}/btop/themes/current.theme";
      }
      {
        source = "lazygit.yml";
        target = "${config.xdg.configHome}/keystone/lazygit/current.yml";
      }
      {
        source = ".";
        target = "${config.xdg.configHome}/themes/current";
      }
    ];
    home.packages = [ switch ];
    systemd.user.services.keystone-theme-appearance = mkIf followSystem {
      Unit = {
        Description = "Follow desktop appearance for automatic Keystone themes";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session-pre.target" ];
      };
      Service.ExecStart = lib.getExe appearance;
      Install.WantedBy = [ "graphical-session.target" ];
    };
    home.sessionVariables.LG_CONFIG_FILE = "${config.xdg.configHome}/lazygit/config.yml,${config.xdg.configHome}/keystone/lazygit/current.yml";
    home.activation.keystoneTerminalTheme = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      KEYSTONE_DEFAULT_MODE="${if followSystem then "system" else "manual"}" \
        KEYSTONE_STATE_HOME="${config.xdg.stateHome}" \
        KEYSTONE_THEME_CATALOGS="${catalogs}" \
        KEYSTONE_THEME_REQUIRED_PATHS="${requiredPaths}" \
        KEYSTONE_THEME_ADAPTERS="${adapters}" \
        KEYSTONE_THEME_HOOKS="${hooks}" \
        KEYSTONE_THEME_RENDER_HOOKS="${renderHooks}" \
        ${selector}/bin/keystone-theme-selector reconcile "${themeCfg.name}"
    '';
  };
}
