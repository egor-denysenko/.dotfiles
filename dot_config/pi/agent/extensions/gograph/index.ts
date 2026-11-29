/**
 * gograph/index.ts — connect the gograph MCP server on demand.
 *
 * gograph (Go symbols, callers, impact, routes) is pinned per project in
 * `tools/go.tool.mod`, and its `go tool` cold start costs seconds. A global
 * mcp.json entry made every Pi session in every repo pay that, for a server
 * that is only meaningful in one project.
 *
 * So nothing runs at load. `gograph_connect` (model) or `/gograph on` (user)
 * registers the server for the current session; `gograph_disconnect` and
 * `/gograph off` remove it again. The project root is the nearest ancestor of
 * the working directory holding `tools/go.tool.mod`.
 */

import type { ExtensionAPI } from '@earendil-works/pi-coding-agent';
import { existsSync } from 'node:fs';
import { dirname, join } from 'node:path';

const SERVER = 'gograph';
const MARKER = join('tools', 'go.tool.mod');
const DESCRIPTION =
  'Go symbols, callers, impact, routes and architecture checks for this project.';

type ServerConfig = {
  command: string;
  args: string[];
  cwd: string;
  env: Record<string, string>;
  exposure: 'codemode';
  description: string;
};

/** Nearest ancestor of `start` that pins gograph, or null. */
function findProjectRoot(start: string): string | null {
  let dir = start;
  for (;;) {
    if (existsSync(join(dir, MARKER))) return dir;
    const parent = dirname(dir);
    if (parent === dir) return null;
    dir = parent;
  }
}

function serverConfig(root: string): ServerConfig {
  return {
    command: 'go',
    args: [
      'tool',
      '-modfile=tools/go.tool.mod',
      'gograph',
      'mcp',
      '.',
      '--exclude-dirs=tools,.agents,node_modules',
    ],
    cwd: root,
    env: { GOWORK: 'off', GOTOOLCHAIN: 'go1.27.2' },
    exposure: 'codemode',
    description: DESCRIPTION,
  };
}

function noProjectMessage(cwd: string): string {
  return (
    `gograph is not set up for ${cwd}: no ${MARKER} in this directory or its parents. ` +
    'gograph only applies to projects that pin it in tools/go.tool.mod.'
  );
}

export default function (pi: ExtensionAPI): void {
  let connected = false;

  const connect = (cwd: string): string => {
    const root = findProjectRoot(cwd);
    if (!root) return noProjectMessage(cwd);
    if (connected) return `gograph is already connected for ${root}.`;
    try {
      pi.registerMcpServer(SERVER, serverConfig(root));
      connected = true;
      return (
        `gograph connected for ${root}. Its tools are now reachable as mcp__${SERVER}__* ` +
        `through codemode — call describeNamespace('${SERVER}') to list them.`
      );
    } catch (error) {
      return `Failed to connect gograph: ${String(error)}`;
    }
  };

  const disconnect = (): string => {
    if (!connected) return 'gograph is not connected.';
    try {
      pi.unregisterMcpServer(SERVER);
      connected = false;
      return 'gograph disconnected.';
    } catch (error) {
      return `Failed to disconnect gograph: ${String(error)}`;
    }
  };

  pi.registerTool({
    name: 'gograph_connect',
    description:
      'Connect the gograph MCP server for this project, exposing Go symbol, caller, ' +
      'impact, route and architecture tools as mcp__gograph__* through codemode. ' +
      'Use it when a task needs Go code intelligence and the mcp_servers section does ' +
      'not list gograph. It costs a few seconds of `go tool` cold start and stays ' +
      'connected for the rest of the session; call gograph_disconnect when done.',
    promptSnippet: 'Connect the project gograph MCP server (Go symbols and callers) for this session',
    parameters: {
      type: 'object',
      properties: {},
      required: [],
    },
    execute: async (
      toolCallId: string | Record<string, unknown>,
      params?: Record<string, unknown>,
      _signal?: unknown,
      _onUpdate?: unknown,
      ctx?: { cwd?: string },
    ) => {
      const cwd = ctx?.cwd ?? process.cwd();
      const text = connect(cwd);
      return { content: [{ type: 'text', text }], details: { connected } };
    },
  });

  pi.registerTool({
    name: 'gograph_disconnect',
    description: 'Disconnect the gograph MCP server for this session.',
    parameters: {
      type: 'object',
      properties: {},
      required: [],
    },
    execute: async () => {
      const text = disconnect();
      return { content: [{ type: 'text', text }], details: { connected } };
    },
  });

  pi.registerCommand('gograph', {
    description: 'Toggle the gograph MCP server: /gograph [on|off|status]',
    getArgumentCompletions: (prefix: string) => {
      const items = ['on', 'off', 'status']
        .filter((value) => value.startsWith(prefix))
        .map((value) => ({ value, label: value }));
      return items.length > 0 ? items : null;
    },
    handler: async (args: string, ctx: { ui: { notify: (text: string, level?: string) => void } }) => {
      const action = (args ?? '').trim().toLowerCase();
      if (action === 'on') return ctx.ui.notify(connect(process.cwd()), 'info');
      if (action === 'off') return ctx.ui.notify(disconnect(), 'info');
      ctx.ui.notify(connected ? 'gograph: connected' : 'gograph: not connected', 'info');
    },
  });
}