import { Router } from 'express';
import { z } from 'zod';
import { HTTP_STATUS } from '../utils/httpStatus.js';
import { LIMITS } from '../config/limits.js';

const credentials = z.object({
  email: z.email().max(LIMITS.EMAIL),
  password: z.string().min(LIMITS.PASSWORD_MIN).max(LIMITS.PASSWORD_MAX),
});

export function createAuthRoutes(authService, { limiter, logger }) {
  const router = Router();
  router.post('/login', limiter, async (req, res) => {
    const parsed = credentials.safeParse(req.body);
    if (!parsed.success) {
      return res.status(HTTP_STATUS.BAD_REQUEST)
        .json({ error: { code: 'VALIDATION_ERROR', message: 'Email and password are required' } });
    }
    const session = await authService.login(parsed.data.email, parsed.data.password);
    // Auditing: успіх і невдача входу без пароля та без email у відкритому вигляді.
    logger?.[session ? 'info' : 'warn']({
      event: session ? 'login_success' : 'login_failed', requestId: req.id, ip: req.ip, role: session?.role,
    }, session ? 'User logged in' : 'Invalid credentials');
    if (!session) {
      return res.status(HTTP_STATUS.UNAUTHORIZED)
        .json({ error: { code: 'INVALID_CREDENTIALS', message: 'Invalid email or password' } });
    }
    return res.json({ data: session });
  });
  return router;
}
