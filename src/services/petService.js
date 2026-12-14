// Кеш «мої тварини» в Redis (cache-aside): читання з кешу, при промаху – з БД і запис із TTL;
// створення тварини інвалідує ключ власника. TTL = 0 вимикає кеш (для замірів «до / після»).
export function createPetService(repository, { redis, ttlSeconds = 0, logger } = {}) {
  const key = ownerId => `pets:owner:${ownerId}`;
  const cacheOn = Boolean(redis) && ttlSeconds > 0;
  return {
    async listForOwner(ownerId) {
      if (cacheOn) {
        const cached = await redis.get(key(ownerId)).catch(() => null);
        if (cached) return { pets: JSON.parse(cached), cache: 'HIT' };
      }
      const pets = await repository.listByOwner(ownerId);
      if (cacheOn) {
        await redis.set(key(ownerId), JSON.stringify(pets), { EX: ttlSeconds })
          .catch(() => logger?.warn({ event: 'cache_write_failed' }, 'Redis cache write failed'));
      }
      return { pets, cache: cacheOn ? 'MISS' : 'OFF' };
    },
    async create(ownerId, data) {
      const pet = await repository.create(ownerId, data);
      if (cacheOn) await redis.del(key(ownerId)).catch(() => {});
      return pet;
    },
  };
}
