import { test } from 'node:test';
import assert from 'node:assert/strict';
import { reconnectDelay } from '../../src/config/redis.js';

test('Redis reconnect uses capped exponential backoff (CR-04)', () => {
  assert.deepEqual([0, 1, 2, 3].map(reconnectDelay), [100, 200, 400, 800]);
  assert.equal(reconnectDelay(10), 5000);
});
