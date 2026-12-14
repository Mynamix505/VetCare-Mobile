import { randomUUID } from 'node:crypto';
import { levelForStatus } from '../config/logger.js';

// Журнал запитів (ПЗ № 25): Monitoring (час і статус), Auditing (хто і що викликав),
// Analytics (маршрут без параметрів запиту – для статистики використання).
export function requestLogger(logger) {
  return (req, res, next) => {
    req.id = randomUUID();
    res.setHeader('X-Request-Id', req.id);
    const started = performance.now();
    res.on('finish', () => {
      logger[levelForStatus(res.statusCode)]({
        event: 'http_request',
        requestId: req.id,
        method: req.method,
        route: req.originalUrl.split('?')[0],
        status: res.statusCode,
        durationMs: Math.round(performance.now() - started),
        ip: req.ip,
        userAgent: req.get('user-agent'),
      }, 'request completed');
    });
    next();
  };
}
