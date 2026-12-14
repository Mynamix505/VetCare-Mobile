import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createLogger, levelForStatus } from '../../src/config/logger.js';

function capture(level = 'info') {
  const lines = [];
  const destination = { write: line => lines.push(JSON.parse(line)) };
  return { logger: createLogger({ level, destination }), lines };
}

test('writes one JSON line with ISO time, text level and service name', () => {
  const { logger, lines } = capture();
  logger.info({ event: 'server_started', port: 3000 }, 'listening');
  assert.equal(lines.length, 1);
  const [record] = lines;
  assert.equal(record.level, 'INFO');
  assert.equal(record.service, 'vetcare-api');
  assert.equal(record.event, 'server_started');
  assert.equal(record.msg, 'listening');
  assert.match(record.time, /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z$/);
});

test('filters records below the configured level', () => {
  const { logger, lines } = capture('warn');
  logger.debug('hidden'); logger.info('hidden'); logger.warn('shown'); logger.error('shown');
  assert.deepEqual(lines.map(r => r.level), ['WARN', 'ERROR']);
});

test('redacts passwords, connection strings and auth headers', () => {
  const { logger, lines } = capture();
  logger.info({
    password: 'p@ss', config: { DATABASE_URL: 'postgres://u:secret@db/vetcare' },
    req: { headers: { authorization: 'Bearer token', cookie: 'sid=1' } },
  }, 'audit');
  const text = JSON.stringify(lines[0]);
  assert.doesNotMatch(text, /p@ss|secret|Bearer token|sid=1/);
  assert.equal(lines[0].password, '[REDACTED]');
});

test('maps HTTP status to log level', () => {
  assert.deepEqual([200, 304, 404, 429, 500, 503].map(levelForStatus),
    ['info', 'info', 'warn', 'warn', 'error', 'error']);
});
