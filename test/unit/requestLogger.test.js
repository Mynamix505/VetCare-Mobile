import { test } from 'node:test';
import assert from 'node:assert/strict';
import { EventEmitter } from 'node:events';
import { requestLogger } from '../../src/middlewares/requestLogger.js';

function run(status, url = '/api/v1/health?token=abc') {
  const calls = [];
  const logger = Object.fromEntries(['info', 'warn', 'error']
    .map(level => [level, (data, msg) => calls.push({ level, data, msg })]));
  const req = { method: 'GET', originalUrl: url, ip: '10.0.0.7', get: () => 'okhttp/4.12' };
  const res = Object.assign(new EventEmitter(), {
    statusCode: status, headers: {}, setHeader(name, value) { this.headers[name] = value; },
  });
  let nextCalled = false;
  requestLogger(logger)(req, res, () => { nextCalled = true; });
  res.emit('finish');
  return { calls, req, res, nextCalled };
}

test('assigns a request id and passes control to the next middleware', () => {
  const { req, res, nextCalled } = run(200);
  assert.ok(nextCalled);
  assert.match(req.id, /^[0-9a-f-]{36}$/);
  assert.equal(res.headers['X-Request-Id'], req.id);
});

test('logs route without query string (no tokens in logs)', () => {
  const { calls } = run(200);
  assert.equal(calls[0].data.route, '/api/v1/health');
  assert.equal(calls[0].data.event, 'http_request');
  assert.equal(calls[0].data.ip, '10.0.0.7');
  assert.equal(typeof calls[0].data.durationMs, 'number');
});

test('chooses INFO / WARN / ERROR by response status', () => {
  assert.equal(run(200).calls[0].level, 'info');
  assert.equal(run(404).calls[0].level, 'warn');
  assert.equal(run(503).calls[0].level, 'error');
});
