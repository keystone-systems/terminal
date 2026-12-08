# Remove agent tooling; AI is install-only

The terminal product no longer installs or manages agents, skills,
conventions, MCP servers or sandboxes. For AI tools it only offers to install
them.

## Removed (breaking)

- Options: `keystone.terminal.aiExtensions`, `keystone.terminal.cliCodingAgents`,
  `keystone.terminal.conventions`, `keystone.terminal.sandbox`,
  `keystone.terminal.agentMail`, `keystone.terminal.grafana` and
  `keystone.terminal.ai.ollama`. Consumers that set any of these, even to
  `false`, must delete the setting.
- Packages under `pkgs.keystone-terminal`: `agent-mail`, `agent-coding-agent`,
  `podman-agent`, `keystone-conventions`, `chrome-devtools-mcp`, `grafana-mcp`,
  `fetch-email-source`, `fetch-forgejo-sources`, `fetch-github-sources`.
- The `conventions/` tree, the vendored `claude-code` npm package, the
  `grafana-mcp-src` flake input, and the retired-agent-assets check.

## Added

- `keystone.terminal.ai.{claudeCode,codex,geminiCli,opencode}.enable`:
  per-CLI toggles under the existing `keystone.terminal.ai.enable`.
- `keystone.terminal.ai.desktop.{chatgpt,claude}.enable`: the vendor desktop
  apps, off by default, x86_64-linux only, unfree. The builder and pins are
  ported from ks-config (`packages/desktop-apps/`). No updater ships with
  them yet.

## Not cleaned up

Files earlier versions wrote into home directories stay where they are:
`~/.claude/CLAUDE.md`, `~/.gemini/GEMINI.md`, `~/.codex/AGENTS.md`, synced
skills, and the MCP entries merged into each tool's config. Remove them by
hand if unwanted.
