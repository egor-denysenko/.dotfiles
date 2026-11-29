Use edit over write.
Test after changes.

Optional private defaults belong in `~/.config/chezmoi/chezmoi.toml` as
`pi_private_default_provider` and `pi_private_default_model`; the template
falls back to `openai` and `gpt-6.1-sol` when they are absent.

## Pi self-documentation (local to this chezmoi directory)

This file is excluded from chezmoi deployment; keep this guidance out of the
global agent instructions and `SYSTEM.md`.

From [Pi's default system prompt](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/src/core/system-prompt.ts),
with runtime path placeholders replaced by package-relative locations.
Pi is installed globally with pnpm (`@earendil-works/pi-coding-agent`).
Locate the installed package through the `pi` executable (follow its symlink or
pnpm shim); do not hard-code a versioned package path.

The shell clears inherited `PI_OFFLINE` so Pi updates and model catalog refreshes
can use the network. When updating from an older running session, still use
`env -u PI_OFFLINE pi update --all`. Use `pi --offline` only for explicit offline
sessions; do not restore a global offline default.

Pi documentation (read only when the user asks about pi itself, its SDK, extensions, themes, skills, or TUI):
- Main documentation: README.md in the installed package
- Additional docs: docs/ in the installed package
- Examples: examples/ in the installed package (extensions, custom tools, SDK)
- When reading pi docs or examples, resolve docs/... under Additional docs and examples/... under Examples, not the current working directory
- When asked about: extensions (docs/extensions.md, examples/extensions/), themes (docs/themes.md), skills (docs/skills.md), prompt templates (docs/prompt-templates.md), TUI components (docs/tui.md), keybindings (docs/keybindings.md), SDK integrations (docs/sdk.md), custom providers (docs/custom-provider.md), adding models (docs/models.md), pi packages (docs/packages.md), environment variables (docs/environment-variables.md), MCP servers (docs/mcp.md)
- When working on pi topics, read the docs and examples, and follow .md cross-references before implementing
- Always read pi .md files completely and follow links to related docs (e.g., tui.md for TUI API details)

## MCP servers

No global MCP servers are configured. `PI_CODING_AGENT_DIR=~/.config/pi/agent`, so
personal servers belong in `~/.config/pi/agent/mcp.json` (not tracked here, because
entries carry credentials and machine paths). Add one with `pi mcp add`, then run
`pi mcp list` and `/reload` in an existing session.

The Fontemple-only `gograph` server is not in `mcp.json`. The `gograph` extension
registers it for a session on demand: `gograph_connect` (model) or `/gograph on`
(user), gated on a `tools/go.tool.mod` marker in the project. Prefer that pattern
for any other expensive, project-specific server.
