import { test } from 'node:test';
import assert from 'node:assert/strict';
import { withTimeout } from '../../src/utils/withTimeout.js';

test('returns the result of a fast operation', async () => {
  assert.equal(await withTimeout(async () => 42, 100), 42);
});

test('rejects when the operation exceeds the limit', async () => {
  await assert.rejects(withTimeout(() => new Promise(() => {}), 10), /timed out/);
});

test('turns a synchronous throw into a rejection', async () => {
  await assert.rejects(withTimeout(() => { throw new Error('boom'); }, 100), /boom/);
});
