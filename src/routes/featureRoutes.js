import { Router } from 'express';

// GET /api/v1/features — клієнт дізнається, які функції ввімкнено на сервері (Feature Flags).
export function createFeatureRoutes(features) {
  const router = Router();
  router.get('/', (_req, res) => res.json({ features }));
  return router;
}
