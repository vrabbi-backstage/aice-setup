#!/usr/bin/env node
// Install baseline AI resources (skills tagged "baseline") from Backstage into ~/.claude/skills.
import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { homedir } from 'node:os';
import path from 'node:path';

const envFile = process.env.AICE_ENV_FILE ?? path.join(homedir(), '.config', 'aice', 'env');
if (existsSync(envFile)) {
  for (const l of readFileSync(envFile, 'utf8').split(/\r?\n/)) {
    const m = l.match(/^([A-Z0-9_]+)="?([^"]*)"?$/);
    if (m && !process.env[m[1]]) process.env[m[1]] = m[2];
  }
}
const url = `${process.env.BACKSTAGE_URL ?? 'http://localhost:7007'}/api/mcp-actions/v1`;
async function call(name, args) {
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json', accept: 'application/json, text/event-stream', authorization: `Bearer ${process.env.BACKSTAGE_MCP_TOKEN}` },
    body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'tools/call', params: { name, arguments: args } }),
  });
  const text = await res.text();
  const line = text.trim().startsWith('{') ? text : text.split('\n').filter(l => l.startsWith('data:')).pop().slice(5);
  const msg = JSON.parse(line);
  if (msg.error || msg.result?.isError) throw new Error(JSON.stringify(msg.error ?? msg.result.content));
  return msg.result.structuredContent;
}
const { resources } = await call('match-ai-resources', { agent: 'claude-code', facts: [], types: ['skill'] });
for (const r of resources.filter(r => r.matchedOn.includes('baseline'))) {
  const b = await call('get-ai-resource-bundle', { entityRef: r.ref });
  const dir = path.join(homedir(), '.claude', 'skills', r.name);
  for (const f of b.files) {
    mkdirSync(path.dirname(path.join(dir, f.path)), { recursive: true });
    writeFileSync(path.join(dir, f.path), f.content);
  }
  console.log(` ok ~/.claude/skills/${r.name} (${b.version})`);
}
