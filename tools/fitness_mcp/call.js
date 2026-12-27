import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StdioClientTransport } from '@modelcontextprotocol/sdk/client/stdio.js';
import { fileURLToPath } from 'node:url';
import { readFileSync } from 'node:fs';

// One-shot smoke test for development. Pass tool arguments via stdin to keep
// personal data out of shell history. Do not run alongside a configured host.
const name = process.argv[2];
const args = JSON.parse(readFileSync(0, 'utf8').trim() || '{}');
const client = new Client({ name: 'train-libre-smoke', version: '1.0.0' });
try {
  await client.connect(new StdioClientTransport({
    command: process.execPath, args: [fileURLToPath(new URL('./server.js', import.meta.url))],
    env: { FITNESS_MCP_TOKEN: process.env.FITNESS_MCP_TOKEN ?? '', FITNESS_MCP_PORT: process.env.FITNESS_MCP_PORT ?? '8741' },
  }));
  const result = name ? await client.callTool({ name, arguments: args }, undefined, { timeout: 130000 }) : await client.listTools();
  console.log(JSON.stringify(result));
  if (result.isError) process.exitCode = 1;
} finally {
  await client.close();
}
