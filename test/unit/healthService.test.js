import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHealthService } from '../../src/services/healthService.js';

test('reports both available dependencies', async () => {
  const service = createHealthService({ checkDatabase: async () => {}, checkRedis: async () => 'PONG' });
  assert.deepEqual(await service.readiness(), {
    status: 'ok', dependencies: { database: 'up', redis: 'up' },
  });
});

test('handles synchronous and asynchronous dependency failures', async () => {
  const service = createHealthService({
    checkDatabase() { throw new Error('private connection string'); },
    async checkRedis() { throw new Error('private redis URL'); },
  });
  assert.deepEqual(await service.readiness(), {
    status: 'unavailable', dependencies: { database: 'down', redis: 'down' },
  });
});

test('bounds readiness wait when a dependency hangs', async () => {
  const service = createHealthService({
    checkDatabase: async () => {},
    checkRedis: () => new Promise(() => {}),
  }, { timeoutMs: 20 });
  assert.deepEqual(await service.readiness(), {
    status: 'unavailable', dependencies: { database: 'up', redis: 'down' },
  });
});

test('logs a WARN monitoring event without connection details', async () => {
  const records = [];
  const logger = { warn: (data, msg) => records.push({ data, msg }) };
  const service = createHealthService({
    checkDatabase: async () => { throw new Error('postgres://user:secret@db'); },
    checkRedis: async () => 'PONG',
  }, { logger });
  await service.readiness();
  assert.equal(records.length, 1);
  assert.equal(records[0].data.event, 'dependency_down');
  assert.deepEqual(records[0].data.dependencies, { database: 'down', redis: 'up' });
  assert.doesNotMatch(JSON.stringify(records), /secret/);
});
