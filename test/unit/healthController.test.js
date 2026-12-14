import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHealthController } from '../../src/controllers/healthController.js';

const res = () => ({
  statusCode: 200, body: undefined,
  status(code) { this.statusCode = code; return this; },
  json(body) { this.body = body; return this; },
});

test('liveness always answers ok', () => {
  const response = res();
  createHealthController({}).live({}, response);
  assert.deepEqual(response.body, { status: 'ok' });
});

test('readiness maps service status to 200 / 503', async () => {
  const ok = res(); const down = res();
  await createHealthController({ readiness: async () => ({ status: 'ok' }) }).ready({}, ok);
  await createHealthController({ readiness: async () => ({ status: 'unavailable' }) }).ready({}, down);
  assert.deepEqual([ok.statusCode, down.statusCode], [200, 503]);
});
