import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createDatabase } from '../../src/config/database.js';
import { createRedis } from '../../src/config/redis.js';
import { createHealthRepository } from '../../src/models/healthRepository.js';
import { createApp } from '../../src/app.js';
import { createLogger } from '../../src/config/logger.js';

// Інтеграційний рівень (ПЗ № 23): справжні PostgreSQL 17 і Redis 7
// (сервіси CI або docker compose up).
// Без INTEGRATION_DATABASE_URL / INTEGRATION_REDIS_URL тести пропускаються.
const { INTEGRATION_DATABASE_URL: dbUrl, INTEGRATION_REDIS_URL: redisUrl } = process.env;
const skip = !dbUrl || !redisUrl ? 'set INTEGRATION_DATABASE_URL and INTEGRATION_REDIS_URL' : false;

async function connect(t, { poolMax = 5, statementTimeoutMs = 5000 } = {}) {
  const database = createDatabase(dbUrl, { poolMax, statementTimeoutMs });
  const redis = createRedis(redisUrl, { connectTimeoutMs: 2000 });
  await Promise.all([database.authenticate(), redis.connect()]);
  t.after(async () => { await database.close(); if (redis.isOpen) redis.destroy(); });
  return { database, redis };
}

test('readiness returns 200 with real PostgreSQL and Redis', { skip }, async t => {
  const { database, redis } = await connect(t);
  const app = createApp({
    healthRepository: createHealthRepository(database, redis), logger: createLogger({ level: 'silent' }),
  });
  const server = app.listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  t.after(() => new Promise(resolve => { server.close(resolve); server.closeAllConnections(); }));
  const response = await fetch(`http://127.0.0.1:${server.address().port}/api/v1/health/ready`);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: 'ok', dependencies: { database: 'up', redis: 'up' } });
});

test('connection pool limits concurrent PostgreSQL connections (DB_POOL_MAX)', { skip }, async t => {
  const { database } = await connect(t, { poolMax: 2 });
  const started = performance.now();
  await Promise.all(Array.from({ length: 6 }, () => database.query('SELECT pg_sleep(0.1)')));
  // 6 запитів по 100 мс через 2 з’єднання виконуються щонайменше в 3 «хвилі».
  assert.ok(performance.now() - started >= 290);
});

test('statement_timeout aborts a slow query (DB_STATEMENT_TIMEOUT_MS)', { skip }, async t => {
  const { database } = await connect(t, { statementTimeoutMs: 200 });
  await assert.rejects(database.query('SELECT pg_sleep(2)'), /statement timeout/);
});

test('Redis round-trip and key expiry work against a real server', { skip }, async t => {
  const { redis } = await connect(t);
  assert.equal(await redis.ping(), 'PONG');
  await redis.set('vetcare:test', 'ok', { PX: 100 });
  assert.equal(await redis.get('vetcare:test'), 'ok');
  await new Promise(resolve => setTimeout(resolve, 150));
  assert.equal(await redis.get('vetcare:test'), null);
});
