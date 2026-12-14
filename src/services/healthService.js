import { withTimeout } from '../utils/withTimeout.js';

export function createHealthService(repository, { timeoutMs = 2000, logger } = {}) {
  return {
    async readiness() {
      const results = await Promise.allSettled([
        withTimeout(() => repository.checkDatabase(), timeoutMs),
        withTimeout(() => repository.checkRedis(), timeoutMs),
      ]);
      const healthy = results.every(result => result.status === 'fulfilled');
      const dependencies = {
        database: results[0].status === 'fulfilled' ? 'up' : 'down',
        redis: results[1].status === 'fulfilled' ? 'up' : 'down',
      };
      // Monitoring: відмова залежності – WARN з назвою залежності, без рядка підключення.
      if (!healthy) logger?.warn({ event: 'dependency_down', dependencies }, 'readiness check failed');
      return { status: healthy ? 'ok' : 'unavailable', dependencies };
    },
  };
}
