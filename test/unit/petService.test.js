import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createPetService } from '../../src/services/petService.js';

function fakeRedis() {
  const store = new Map();
  return {
    store,
    get: async key => store.get(key) ?? null,
    set: async (key, value) => { store.set(key, value); },
    del: async key => { store.delete(key); },
  };
}

test('cache-aside: first read is MISS from DB, second is HIT from Redis', async () => {
  let dbReads = 0;
  const repo = { listByOwner: async () => { dbReads += 1; return [{ id: 1, name: 'Луна' }]; } };
  const service = createPetService(repo, { redis: fakeRedis(), ttlSeconds: 30 });
  assert.equal((await service.listForOwner(4)).cache, 'MISS');
  const second = await service.listForOwner(4);
  assert.equal(second.cache, 'HIT');
  assert.deepEqual(second.pets, [{ id: 1, name: 'Луна' }]);
  assert.equal(dbReads, 1);
});

test('creating a pet invalidates the owner cache; TTL 0 disables caching', async () => {
  const redis = fakeRedis();
  const repo = {
    listByOwner: async () => [],
    create: async (owner, data) => ({ id: 9, ownerId: owner, ...data }),
  };
  const cached = createPetService(repo, { redis, ttlSeconds: 30 });
  await cached.listForOwner(4);
  assert.ok(redis.store.has('pets:owner:4'));
  await cached.create(4, { name: 'Рекс', species: 'Собака' });
  assert.equal(redis.store.has('pets:owner:4'), false);
  const off = createPetService(repo, { redis, ttlSeconds: 0 });
  assert.equal((await off.listForOwner(4)).cache, 'OFF');
  assert.equal(redis.store.size, 0);
});

test('Redis outage does not break reads (cache is optional)', async () => {
  const broken = { get: async () => { throw new Error('down'); }, set: async () => { throw new Error('down'); } };
  const warnings = [];
  const service = createPetService({ listByOwner: async () => [{ id: 2 }] },
    { redis: broken, ttlSeconds: 30, logger: { warn: data => warnings.push(data.event) } });
  const result = await service.listForOwner(1);
  assert.deepEqual(result.pets, [{ id: 2 }]);
  assert.deepEqual(warnings, ['cache_write_failed']);
});
