import { test } from 'node:test';
import assert from 'node:assert/strict';

// Наскрізний рівень (ПЗ № 23): розгорнутий Docker-образ API + PostgreSQL + Redis
// (scripts/deploy_smoke.sh).
// Сценарій клієнта: перевірка стану → отримання прапорців функцій → помилка невідомого маршруту.
const base = process.env.E2E_BASE_URL;
const skip = base ? false : 'set E2E_BASE_URL to a deployed API';

test('mobile client start-up scenario against the deployed stack', { skip }, async () => {
  const ready = await fetch(`${base}/api/v1/health/ready`);
  assert.equal(ready.status, 200);
  assert.equal((await ready.json()).status, 'ok');
  const flags = await fetch(`${base}/api/v1/features`);
  const { features } = await flags.json();
  assert.equal(typeof features.newUi, 'boolean');
  assert.equal(flags.headers.get('cache-control'), 'no-store');
});

test('deployed API sends security headers and a request id', { skip }, async () => {
  const response = await fetch(`${base}/api/v1/health`);
  assert.equal(response.status, 200);
  assert.ok(response.headers.get('x-request-id'));
  assert.equal(response.headers.get('x-content-type-options'), 'nosniff');
  assert.equal(response.headers.get('x-powered-by'), null);
});

test('unknown route returns a JSON error instead of an HTML stack trace', { skip }, async () => {
  const response = await fetch(`${base}/api/v1/unknown`);
  assert.equal(response.status, 404);
  assert.deepEqual(await response.json(), { error: { code: 'NOT_FOUND', message: 'Route not found' } });
});
