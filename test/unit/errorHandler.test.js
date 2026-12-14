import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createErrorHandler, notFound } from '../../src/middlewares/errorHandler.js';

function response() {
  return {
    headersSent: false, statusCode: 200, body: undefined,
    status(code) { this.statusCode = code; return this; },
    json(body) { this.body = body; return this; },
  };
}
const silent = { error() {} };

test('notFound answers 404 with a JSON error code', () => {
  const res = response();
  notFound({}, res);
  assert.equal(res.statusCode, 404);
  assert.equal(res.body.error.code, 'NOT_FOUND');
});

test('maps body-parser errors to 400 and 413', () => {
  const handler = createErrorHandler(silent);
  const bad = response(); handler({ type: 'entity.parse.failed' }, {}, bad, () => {});
  const big = response(); handler({ type: 'entity.too.large' }, {}, big, () => {});
  assert.deepEqual([bad.statusCode, big.statusCode], [400, 413]);
});

test('hides the stack in production but logs the error type', () => {
  const logged = [];
  const handler = createErrorHandler({ error: data => logged.push(data) }, { exposeStack: false });
  const res = response();
  handler(new TypeError('db password=secret'), { id: 'req-1' }, res, () => {});
  assert.equal(res.statusCode, 500);
  assert.equal(res.body.error.message, 'Internal server error');
  assert.equal(logged[0].errorName, 'TypeError');
  assert.equal(logged[0].requestId, 'req-1');
  assert.equal(logged[0].stack, undefined);
});

test('includes the stack outside production and delegates when headers are sent', () => {
  const logged = [];
  const handler = createErrorHandler({ error: data => logged.push(data) }, { exposeStack: true });
  handler(new Error('x'), {}, response(), () => {});
  assert.match(logged[0].stack, /Error: x/);
  let forwarded;
  handler(new Error('late'), {}, { ...response(), headersSent: true }, error => { forwarded = error; });
  assert.equal(forwarded.message, 'late');
});
