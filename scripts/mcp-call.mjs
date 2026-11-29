#!/usr/bin/env node
// Tiny MCP client for scripts:  node mcp-call.mjs <tool> '<json args>'   |   node mcp-call.mjs tools/list
const [tool, args = '{}'] = process.argv.slice(2);
const url = `${process.env.BACKSTAGE_URL ?? 'http://localhost:7007'}/api/mcp-actions/v1`;
const body =
  tool === 'tools/list'
    ? { jsonrpc: '2.0', id: 1, method: 'tools/list' }
    : { jsonrpc: '2.0', id: 1, method: 'tools/call', params: { name: tool, arguments: JSON.parse(args) } };
const res = await fetch(url, {
  method: 'POST',
  headers: { 'content-type': 'application/json', accept: 'application/json, text/event-stream', authorization: `Bearer ${process.env.BACKSTAGE_MCP_TOKEN}` },
  body: JSON.stringify(body),
});
const text = await res.text();
const line = text.trim().startsWith('{') ? text : text.split('\n').filter(l => l.startsWith('data:')).pop()?.slice(5);
const msg = JSON.parse(line ?? '{}');
if (msg.error || msg.result?.isError) {
  console.error(JSON.stringify(msg.error ?? msg.result.content));
  process.exit(1);
}
console.log(JSON.stringify(tool === 'tools/list' ? msg.result.tools.map(t => t.name) : msg.result.structuredContent, null, 2));
