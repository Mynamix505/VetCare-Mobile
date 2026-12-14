import { createClient } from 'redis';

const BASE_DELAY_MS = 100;
const MAX_DELAY_MS = 5000;

// CR-04: експоненційне перепідключення (100, 200, 400 мс … ≤ 5 с)
// замість reconnectStrategy: false.
export const reconnectDelay = retries => Math.min(2 ** retries * BASE_DELAY_MS, MAX_DELAY_MS);

export function createRedis(url, { connectTimeoutMs } = {}, logger = console) {
  const client = createClient({
    url,
    disableOfflineQueue: true,
    socket: { connectTimeout: connectTimeoutMs, reconnectStrategy: reconnectDelay },
  });
  client.on('error', () => logger.error('Redis connection error'));
  return client;
}
