import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readEnv } from '../../src/config/env.js';

test('environment validation rejects invalid ports and missing connections', () => {
  assert.throws(() => readEnv({}), /DATABASE_URL/);
  const base = {
    DATABASE_URL: 'postgres://localhost/vetcare', REDIS_URL: 'redis://localhost:6379', JWT_SECRET: 'x'.repeat(32),
  };
  assert.equal(readEnv(base).PORT, 3000);
  assert.throws(() => readEnv({ ...base, PORT: '70000' }), /PORT/);
  assert.throws(() => readEnv({ ...base, DATABASE_URL: 'https://localhost' }), /DATABASE_URL/);
});

test('environment variables configure tunables and feature flags (12-Factor)', () => {
  const base = {
    DATABASE_URL: 'postgres://localhost/vetcare', REDIS_URL: 'redis://localhost:6379', JWT_SECRET: 'x'.repeat(32),
  };
  const defaults = readEnv(base);
  assert.equal(defaults.DB_POOL_MAX, 5);
  assert.equal(defaults.SHUTDOWN_TIMEOUT_MS, 10000);
  assert.deepEqual(defaults.features, { newUi: false, appointments: false, reminders: false });
  const custom = readEnv({
    ...base, DB_POOL_MAX: '20', ENABLE_NEW_UI: 'true', ENABLE_REMINDERS: '1',
  });
  assert.equal(custom.DB_POOL_MAX, 20);
  assert.deepEqual(custom.features, { newUi: true, appointments: false, reminders: true });
  assert.throws(() => readEnv({ ...base, ENABLE_NEW_UI: 'yes' }), /ENABLE_NEW_UI/);
  assert.throws(() => readEnv({ ...base, JSON_BODY_LIMIT: '100' }), /JSON_BODY_LIMIT/);
});

test('LOG_LEVEL and CORS_ORIGINS are read from the environment (ПЗ № 25)', () => {
  const base = {
    DATABASE_URL: 'postgres://localhost/vetcare', REDIS_URL: 'redis://localhost:6379', JWT_SECRET: 'x'.repeat(32),
  };
  assert.equal(readEnv(base).LOG_LEVEL, 'info');
  assert.equal(readEnv({ ...base, LOG_LEVEL: 'debug' }).LOG_LEVEL, 'debug');
  assert.throws(() => readEnv({ ...base, LOG_LEVEL: 'verbose' }), /LOG_LEVEL/);
  assert.deepEqual(readEnv({ ...base, CORS_ORIGINS: 'https://a.ua, https://b.ua,' }).corsOrigins,
    ['https://a.ua', 'https://b.ua']);
});

test('JWT_SECRET is required, at least 32 chars and not the template value in production', () => {
  const base = { DATABASE_URL: 'postgres://localhost/vetcare', REDIS_URL: 'redis://localhost:6379' };
  assert.throws(() => readEnv(base), /JWT_SECRET/);
  assert.throws(() => readEnv({ ...base, JWT_SECRET: 'short' }), /JWT_SECRET/);
  const template = 'change-me-to-a-random-64-char-hex-string-0000000000';
  assert.equal(readEnv({ ...base, JWT_SECRET: template }).JWT_SECRET, template);
  assert.throws(() => readEnv({ ...base, NODE_ENV: 'production', JWT_SECRET: template }), /JWT_SECRET/);
  assert.equal(readEnv({ ...base, JWT_SECRET: 'a'.repeat(64) }).CACHE_TTL_SECONDS, 30);
});
