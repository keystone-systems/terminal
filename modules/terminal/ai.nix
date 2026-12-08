# AI tools: an offer to install, nothing more.
#
# The terminal product installs the coding CLIs and, on request, the vendor
# desktop apps. It does not write their configuration, instruction files,
# skills, MCP servers or sandboxes. Each tool owns its own state.
{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.keystone.terminal;
  aiCfg = cfg.ai;
  mkCli =
    name:
    mkOption {
      type = types.bool;
      default = true;
      description = "Install ${name} when keystone.terminal.ai.enable is set.";
    };
  mkDesktopApp = name: attr: {
    enable = mkEnableOption "the ${name} desktop app (x86_64-linux, unfree)";
    package = mkOption {
      type = types.package;
      default = pkgs.keystone-terminal.desktop-apps.${attr};
      defaultText = literalExpression "pkgs.keystone-terminal.desktop-apps.${attr}";
      description = "Package providing the ${name} desktop app.";
    };
  };
in
{
  options.keystone.terminal.ai = {
    enable = mkOption {
      type = types.bool;
      default = pkgs.stdenv.hostPlatform.isLinux;
      description = "Install AI coding CLIs (Claude Code, Codex, Gemini CLI, OpenCode).";
    };

    claudeCode.enable = mkCli "Claude Code";
    codex.enable = mkCli "Codex";
    geminiCli.enable = mkCli "Gemini CLI";
    opencode.enable = mkCli "OpenCode";

    desktop = {
      chatgpt = mkDesktopApp "ChatGPT" "chatgpt";
      claude = mkDesktopApp "Claude" "claude-desktop";
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion =
          !(aiCfg.desktop.chatgpt.enable || aiCfg.desktop.claude.enable)
          || pkgs.stdenv.hostPlatform.system == "x86_64-linux";
        message = "keystone.terminal.ai.desktop.* apps are only packaged for x86_64-linux.";
      }
    ];

    home.packages =
      optionals aiCfg.enable (
        optional aiCfg.claudeCode.enable pkgs.keystone-terminal.claude-code
        ++ optional aiCfg.codex.enable pkgs.keystone-terminal.codex
        ++ optional aiCfg.geminiCli.enable pkgs.keystone-terminal.gemini-cli
        ++ optional aiCfg.opencode.enable pkgs.keystone-terminal.opencode
      )
      # The ChatGPT app bundles Codex, whose Linux sandbox needs bwrap on PATH.
      ++ optionals aiCfg.desktop.chatgpt.enable [
        aiCfg.desktop.chatgpt.package
        pkgs.bubblewrap
      ]
      ++ optional aiCfg.desktop.claude.enable aiCfg.desktop.claude.package;
  };
}
