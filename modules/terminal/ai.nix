# AI tools: an offer to install, nothing more.
#
# The terminal product installs the coding CLIs. It does not write their
# configuration, instruction files, skills, MCP servers or sandboxes. Each
# tool owns its own state. The matching desktop apps live in
# ks.systems/desktop (keystone.desktop.ai), which follows these toggles.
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

  };

  config = mkIf (cfg.enable && aiCfg.enable) {
    home.packages =
      optional aiCfg.claudeCode.enable pkgs.keystone-terminal.claude-code
      ++ optional aiCfg.codex.enable pkgs.keystone-terminal.codex
      ++ optional aiCfg.geminiCli.enable pkgs.keystone-terminal.gemini-cli
      ++ optional aiCfg.opencode.enable pkgs.keystone-terminal.opencode;
  };
}
