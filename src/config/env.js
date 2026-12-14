import { z } from 'zod';
import { LIMITS, LOGIN_WINDOW_MINUTES, MS } from './limits.js';

// 12-Factor App, фактор III «Config»: усе, що відрізняється між середовищами, читається зі змінних
// середовища. Значення за замовчуванням безпечні для локальної розробки (ПЗ № 17).
const MAX_PORT = 65535;
const DEFAULT_PORT = 3000;
const DEFAULT_DB_POOL_MAX = 5;
const DEFAULT_TIMEOUT_MS = 5000;
const DEFAULT_SHUTDOWN_TIMEOUT_MS = 10000;
const MAX_TIMEOUT_MS = 60000;
const MAX_DB_POOL = 100;
const DEFAULT_LOGIN_LIMIT = 5;
const DEFAULT_LOGIN_WINDOW_MS = LOGIN_WINDOW_MINUTES * MS.MINUTE;
const MAX_WINDOW_MS = MS.DAY;
const DEFAULT_CACHE_TTL = 30;
const MAX_CACHE_TTL = 3600;

const flag = z.enum(['true', 'false', '1', '0']).default('false')
  .transform(value => value === 'true' || value === '1');
const positiveInt = (fallback, max) => z.coerce.number().int().min(1).max(max).default(fallback);

const schema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),
  PORT: positiveInt(DEFAULT_PORT, MAX_PORT),
  DATABASE_URL: z.url().refine(value => /^postgres(?:ql)?:/.test(value)),
  REDIS_URL: z.url().refine(value => /^rediss?:/.test(value)),
  CORS_ORIGINS: z.string().default(''),
  JSON_BODY_LIMIT: z.string().regex(/^\d+(?:kb|mb)$/).default('100kb'),
  DB_POOL_MAX: positiveInt(DEFAULT_DB_POOL_MAX, MAX_DB_POOL),
  DB_STATEMENT_TIMEOUT_MS: positiveInt(DEFAULT_TIMEOUT_MS, MAX_TIMEOUT_MS),
  REDIS_CONNECT_TIMEOUT_MS: positiveInt(DEFAULT_TIMEOUT_MS, MAX_TIMEOUT_MS),
  SHUTDOWN_TIMEOUT_MS: positiveInt(DEFAULT_SHUTDOWN_TIMEOUT_MS, MAX_TIMEOUT_MS),
  // Безпека релізу 2.0: секрет підпису JWT (≥ 32 символи), час життя токена, ліміт спроб входу.
  JWT_SECRET: z.string().min(LIMITS.JWT_SECRET_MIN),
  JWT_TTL: z.string().regex(/^\d+[smh]$/).default('15m'),
  LOGIN_RATE_LIMIT: positiveInt(DEFAULT_LOGIN_LIMIT, MAX_DB_POOL),
  LOGIN_RATE_WINDOW_MS: positiveInt(DEFAULT_LOGIN_WINDOW_MS, MAX_WINDOW_MS),
  // Кеш «мої тварини» в Redis, с; 0 – вимкнено.
  CACHE_TTL_SECONDS: z.coerce.number().int().min(0).max(MAX_CACHE_TTL).default(DEFAULT_CACHE_TTL),
  // Feature Flags: функціональність вмикається без зміни коду та повторної збірки.
  ENABLE_NEW_UI: flag,
  ENABLE_APPOINTMENTS: flag,
  ENABLE_REMINDERS: flag,
});

// Шаблонний секрет із .env.example у production заборонений.
const productionSafe = schema.refine(
  env => env.NODE_ENV !== 'production' || !env.JWT_SECRET.startsWith('change-me'),
  { path: ['JWT_SECRET'] },
);

export function readEnv(source = process.env) {
  const result = productionSafe.safeParse(source);
  if (!result.success) {
    const keys = [...new Set(result.error.issues.map(issue => issue.path.join('.')))];
    throw new Error(`Invalid environment variables: ${keys.join(', ')}`);
  }
  const data = result.data;
  return {
    ...data,
    corsOrigins: data.CORS_ORIGINS.split(',').map(value => value.trim()).filter(Boolean),
    features: Object.freeze({
      newUi: data.ENABLE_NEW_UI,
      appointments: data.ENABLE_APPOINTMENTS,
      reminders: data.ENABLE_REMINDERS,
    }),
  };
}
