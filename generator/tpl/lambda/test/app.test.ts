import { test } from 'node:test';
import assert from 'node:assert/strict';
import { route } from '../src/app.js';

test('status route', async () => {
  const res = await route('GET', '/status', undefined);
  assert.equal(res.status, 200);
});
