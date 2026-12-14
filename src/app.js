import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { createHealthRoutes } from './routes/healthRoutes.js';
import { createFeatureRoutes } from './routes/featureRoutes.js';
import { createHealthService } from './services/healthService.js';
import { requestLogger } from './middlewares/requestLogger.js';
import { createErrorHandler, notFound } from './middlewares/errorHandler.js';

const NO_FEATURES = Object.freeze({ newUi: false, appointments: false, reminders: false });

export function createApp({
  healthRepository, corsOrigins = [], logger = console,
  features = NO_FEATURES, jsonBodyLimit = '100kb', exposeStack = false,
}) {
  const app = express();
  app.disable('x-powered-by');
  app.use(requestLogger(logger));
  app.use(helmet());
  app.use(cors({ origin: corsOrigins }));
  app.use(express.json({ limit: jsonBodyLimit }));
  app.use('/api/v1/health', createHealthRoutes(createHealthService(healthRepository)));
  app.use('/api/v1/features', createFeatureRoutes(features));
  app.use(notFound);
  app.use(createErrorHandler(logger, { exposeStack }));
  return app;
}
