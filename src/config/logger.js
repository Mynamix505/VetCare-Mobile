import pino from 'pino';
import { HTTP_STATUS } from '../utils/httpStatus.js';

// ПЗ № 25: структуроване журналювання замість console.log.
// Кожен запис – один JSON-рядок (stdout, 12-Factor XI «Logs»), тому журнали
// можна фільтрувати за рівнем, requestId або подією без розбору тексту.
export const REDACTED_PATHS = [
  'password', '*.password', 'DATABASE_URL', '*.DATABASE_URL', 'REDIS_URL', '*.REDIS_URL',
  'headers.authorization', 'headers.cookie', '*.headers.authorization', '*.headers.cookie',
];

export function createLogger({ level = 'info', service = 'vetcare-api', destination } = {}) {
  return pino({
    level,
    base: { service },
    timestamp: pino.stdTimeFunctions.isoTime,
    // Рівень текстом (INFO/WARN/ERROR) – читається людиною і фільтрується в Loki/ELK.
    formatters: { level: label => ({ level: label.toUpperCase() }) },
    redact: { paths: REDACTED_PATHS, censor: '[REDACTED]' },
  }, destination);
}

/** Рівень запису про HTTP-запит за кодом відповіді: 5xx – ERROR, 4xx – WARN, інакше INFO. */
export function levelForStatus(status) {
  if (status >= HTTP_STATUS.INTERNAL_SERVER_ERROR) return 'error';
  if (status >= HTTP_STATUS.BAD_REQUEST) return 'warn';
  return 'info';
}
