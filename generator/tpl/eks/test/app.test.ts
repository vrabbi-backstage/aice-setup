import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';

test('status endpoint', async () => {
  const server = createApp().listen(0);
  const { port } = server.address() as { port: number };
  const res = await fetch(`http://localhost:${port}/status`);
  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), { service: '__NAME__', ok: true });
  server.close();
});
