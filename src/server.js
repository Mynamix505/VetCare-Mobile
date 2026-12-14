import { createApp } from './app.js';
import { readEnv } from './config/env.js';
import { createDatabase } from './config/database.js';
import { createRedis } from './config/redis.js';
import { createHealthRepository } from './models/healthRepository.js';

function createDependencies(config) {
  const database = createDatabase(config.DATABASE_URL, {
    poolMax: config.DB_POOL_MAX, statementTimeoutMs: config.DB_STATEMENT_TIMEOUT_MS,
  });
  const redis = createRedis(config.REDIS_URL, {
    connectTimeoutMs: config.REDIS_CONNECT_TIMEOUT_MS,
  });
  const close = () => Promise.allSettled([
    database.close(),
    Promise.resolve().then(() => { if (redis.isOpen) redis.destroy(); }),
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

function registerShutdown(server, closeDependencies, timeoutMs) {
  let stopping = false;
  const shutdown = signal => {
    if (stopping) return;
    stopping = true;
    console.info(`${signal} received: closing HTTP server and connections`);
    const deadline = setTimeout(() => process.exit(1), timeoutMs);
    deadline.unref();
    server.close(async () => {
      await closeDependencies();
      clearTimeout(deadline);
      console.info('Graceful shutdown complete');
    });
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
}

async function main() {
  const config = readEnv();
  const deps = createDependencies(config);
  try {
    const connections = await Promise.allSettled([
      deps.database.authenticate(), deps.redis.connect(),
    ]);
    if (connections.some(result => result.status === 'rejected')) {
      throw new Error('Cannot connect to PostgreSQL or Redis');
    }
    const app = createApp({
      healthRepository: createHealthRepository(deps.database, deps.redis),
      corsOrigins: config.corsOrigins,
      features: config.features,
      jsonBodyLimit: config.JSON_BODY_LIMIT,
      exposeStack: config.NODE_ENV !== 'production',
    });
    const server = await listen(app, config.PORT);
    console.info(`VetCare API listening on port ${config.PORT} (${config.NODE_ENV})`);
    registerShutdown(server, deps.close, config.SHUTDOWN_TIMEOUT_MS);
  } catch (error) {
    await deps.close();
    throw error;
  }
}

main().catch(() => {
  console.error('Startup failed. Check environment variables and PostgreSQL/Redis availability.');
  process.exitCode = 1;
});
