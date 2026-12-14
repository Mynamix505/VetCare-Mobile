import { rateLimit } from 'express-rate-limit';
import { RedisStore } from 'rate-limit-redis';
import { HTTP_STATUS } from '../utils/httpStatus.js';

// Захист входу від перебору паролів: N спроб на IP за вікно. Лічильник у Redis,
// тому ліміт спільний для всіх екземплярів API (горизонтальне масштабування, ПЗ № 17).
export function createLoginLimiter({ limit, windowMs, redis, logger }) {
  return rateLimit({
    windowMs, limit, standardHeaders: 'draft-8', legacyHeaders: false,
    ...(redis && { store: new RedisStore({ prefix: 'rl:login:', sendCommand: (...args) => redis.sendCommand(args) }) }),
    handler: (req, res) => {
      logger?.warn({ event: 'login_rate_limited', requestId: req.id, ip: req.ip }, 'Too many login attempts');
      res.status(HTTP_STATUS.TOO_MANY_REQUESTS)
        .json({ error: { code: 'TOO_MANY_REQUESTS', message: 'Too many login attempts, try later' } });
    },
  });
}
