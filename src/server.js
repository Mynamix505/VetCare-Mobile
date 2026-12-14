import { createApp } from './app.js';
import { readEnv } from './config/env.js';
import { createDatabase } from './config/database.js';
import { createRedis } from './config/redis.js';
import { createHealthRepository } from './models/healthRepository.js';
import { defineModels } from './models/schema.js';
import { createPetRepository, createUserRepository } from './repositories/petRepository.js';
import { createAuthService, createTokenService } from './services/authService.js';
import { createPetService } from './services/petService.js';
import { createLoginLimiter } from './middlewares/rateLimit.js';
import { createLogger } from './config/logger.js';
import { withTimeout } from './utils/withTimeout.js';

function createDependencies(config, logger) {
  const database = createDatabase(config.DATABASE_URL, {
    poolMax: config.DB_POOL_MAX, statementTimeoutMs: config.DB_STATEMENT_TIMEOUT_MS,
  });
  const redis = createRedis(config.REDIS_URL, {
    connectTimeoutMs: config.REDIS_CONNECT_TIMEOUT_MS,
  }, logger);
  const close = () => Promise.allSettled([
    database.close(),
    // destroy() зупиняє і спроби перепідключення; для вже закритого клієнта помилку ігноруємо.
    Promise.resolve().then(() => redis.destroy()).catch(() => {}),
  ]);
  return { database, redis, close };
}

async function listen(app, port) {
  const server = app.listen(port);
  await new Promise((resolve, reject) => {
    server.once('listening', resolve);
    server.once('error', reject);
  });
  return server;
}

function registerShutdown(server, closeDependencies, timeoutMs, logger) {
  let stopping = false;
  const shutdown = signal => {
    if (stopping) return;
    stopping = true;
    logger.info({ event: 'shutdown_started', signal }, `${signal} received: closing HTTP server and connections`);
    const deadline = setTimeout(() => {
      logger.fatal({ event: 'shutdown_timeout', timeoutMs }, 'Graceful shutdown timed out');
      process.exit(1);
    }, timeoutMs);
    deadline.unref();
    server.close(async () => {
      await closeDependencies();
      clearTimeout(deadline);
      logger.info({ event: 'shutdown_complete' }, 'Graceful shutdown complete');
    });
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
}

// ПЗ № 25 (Debugging): журнал показав, що з reconnectStrategy connect() недоступного Redis
// ніколи не завершується і процес «висить». Старт тепер обмежено в часі.
async function connectDependencies(deps, config, logger) {
  const startupTimeoutMs = config.REDIS_CONNECT_TIMEOUT_MS * 2;
  const connections = await Promise.allSettled([
    deps.database.authenticate(), withTimeout(() => deps.redis.connect(), startupTimeoutMs),
  ]);
  if (connections.some(result => result.status === 'rejected')) {
    const failed = ['database', 'redis'].filter((_, i) => connections[i].status === 'rejected');
    logger.error({ event: 'startup_dependency_failed', failed }, 'Cannot connect to dependencies');
    throw new Error('Cannot connect to PostgreSQL or Redis');
  }
}

// Реліз 2.0: моделі, сервіси автентифікації, RBAC, кеш і ліміт входу.
async function createApi(deps, config, logger) {
  const models = defineModels(deps.database);
  await deps.database.sync();
  const users = createUserRepository(models);
  const tokens = createTokenService(config.JWT_SECRET, config.JWT_TTL);
  return {
    users, tokens,
    authService: createAuthService(users, tokens),
    petService: createPetService(createPetRepository(models),
      { redis: deps.redis, ttlSeconds: config.CACHE_TTL_SECONDS, logger }),
    limiter: createLoginLimiter({
      limit: config.LOGIN_RATE_LIMIT, windowMs: config.LOGIN_RATE_WINDOW_MS,
      redis: deps.redis, logger,
    }),
  };
}

// Auditing: з якою конфігурацією стартував процес (без секретів).
function logStarted(logger, config) {
  logger.info({
    event: 'server_started', port: config.PORT, env: config.NODE_ENV,
    features: config.features, dbPoolMax: config.DB_POOL_MAX, cacheTtl: config.CACHE_TTL_SECONDS,
    pid: process.pid,
  }, `VetCare API listening on port ${config.PORT} (${config.NODE_ENV})`);
}

const bootLogger = createLogger({ level: process.env.LOG_LEVEL || 'info' });

async function main() {
  const config = readEnv();
  const logger = createLogger({ level: config.LOG_LEVEL });
  const deps = createDependencies(config, logger);
  try {
    await connectDependencies(deps, config, logger);
    const api = await createApi(deps, config, logger);
    const app = createApp({
      api,
      healthRepository: createHealthRepository(deps.database, deps.redis),
      logger,
      corsOrigins: config.corsOrigins,
      features: config.features,
      jsonBodyLimit: config.JSON_BODY_LIMIT,
      exposeStack: config.NODE_ENV !== 'production',
    });
    const server = await listen(app, config.PORT);
    logStarted(logger, config);
    registerShutdown(server, deps.close, config.SHUTDOWN_TIMEOUT_MS, logger);
  } catch (error) {
    await deps.close();
    throw error;
  }
}

main().catch(error => {
  bootLogger.fatal({ event: 'startup_failed', errorName: error.name, reason: error.message },
    'Startup failed. Check environment variables and PostgreSQL/Redis availability.');
  process.exitCode = 1;
});
