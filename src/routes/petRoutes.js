import { Router } from 'express';
import { z } from 'zod';
import { requireRole } from '../middlewares/auth.js';
import { HTTP_STATUS } from '../utils/httpStatus.js';
import { LIMITS } from '../config/limits.js';

const text = max => z.string().trim().min(1).max(max);
const petInput = z.object({
  name: text(LIMITS.PET_NAME),
  species: text(LIMITS.PET_SPECIES),
  breed: text(LIMITS.PET_BREED).optional(),
});

// RBAC: тварини власника читає і створює лише роль owner; адмін-маршрут – лише admin.
export function createPetRoutes(petService, { logger }) {
  const router = Router();
  router.get('/', requireRole(['owner'], logger), async (req, res) => {
    const { pets, cache } = await petService.listForOwner(req.user.id);
    res.set('X-Cache', cache).json({ data: pets });
  });
  router.post('/', requireRole(['owner'], logger), async (req, res) => {
    const parsed = petInput.safeParse(req.body);
    if (!parsed.success) {
      return res.status(HTTP_STATUS.BAD_REQUEST)
        .json({ error: { code: 'VALIDATION_ERROR', message: 'name and species are required' } });
    }
    const pet = await petService.create(req.user.id, parsed.data);
    return res.status(HTTP_STATUS.CREATED).json({ data: pet });
  });
  return router;
}

export function createAdminRoutes(users, { logger }) {
  const router = Router();
  router.get('/users', requireRole(['admin'], logger), async (_req, res) => {
    res.json({ data: await users.listUsers() });
  });
  return router;
}
