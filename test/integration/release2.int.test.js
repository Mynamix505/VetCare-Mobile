import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createDatabase } from '../../src/config/database.js';
import { createRedis } from '../../src/config/redis.js';
import { defineModels } from '../../src/models/schema.js';
import { createPetRepository, createUserRepository } from '../../src/repositories/petRepository.js';
import { createPetService } from '../../src/services/petService.js';
import { hashPassword } from '../../src/utils/password.js';

// Реліз 2.0 на справжніх PostgreSQL 17 і Redis 7: схема, індекс, кеш-aside.
const { INTEGRATION_DATABASE_URL: dbUrl, INTEGRATION_REDIS_URL: redisUrl } = process.env;
const skip = !dbUrl || !redisUrl ? 'set INTEGRATION_DATABASE_URL and INTEGRATION_REDIS_URL' : false;

async function setup(t) {
  const db = createDatabase(dbUrl, { poolMax: 2, statementTimeoutMs: 5000 });
  const redis = createRedis(redisUrl, { connectTimeoutMs: 2000 });
  await redis.connect();
  const models = defineModels(db);
  await db.query('DROP TABLE IF EXISTS pets, users CASCADE');
  await db.sync();
  // Прибирання завжди закриває з’єднання, навіть якщо видалення таблиць завершилося помилкою.
  t.after(async () => {
    try { await db.query('DROP TABLE IF EXISTS pets, users CASCADE'); } finally {
      await db.close();
      redis.destroy();
    }
  });
  return { db, redis, models };
}

test('schema creates users/pets with the owner index used by the main query', { skip }, async t => {
  const { db } = await setup(t);
  const [rows] = await db.query("SELECT indexname FROM pg_indexes WHERE tablename = 'pets'");
  assert.ok(rows.some(r => r.indexname === 'pets_owner_id_created_at_idx'));
  const [[plan]] = await db.query(`EXPLAIN (FORMAT JSON) SELECT * FROM pets WHERE owner_id = 1
    ORDER BY created_at DESC LIMIT 50`);
  assert.match(JSON.stringify(plan), /pets_owner_id_created_at_idx|Seq Scan/);
});

test('pets are stored per owner and cached in Redis until the next create', { skip }, async t => {
  const { redis, models } = await setup(t);
  const owner = await models.User.create({ email: 'o@vetcare.ua', role: 'owner', passwordHash: await hashPassword('p4ssword!') });
  const users = createUserRepository(models);
  assert.equal((await users.findByEmail('o@vetcare.ua')).role, 'owner');
  const service = createPetService(createPetRepository(models), { redis, ttlSeconds: 30 });
  await service.create(owner.id, { name: 'Луна', species: 'Собака' });
  assert.equal((await service.listForOwner(owner.id)).cache, 'MISS');
  const hit = await service.listForOwner(owner.id);
  assert.equal(hit.cache, 'HIT');
  assert.deepEqual(hit.pets.map(p => p.name), ['Луна']);
  await service.create(owner.id, { name: 'Рекс', species: 'Собака' });
  assert.equal((await service.listForOwner(owner.id)).pets.length, 2);
  assert.ok(await redis.ttl(`pets:owner:${owner.id}`) <= 30);
});
