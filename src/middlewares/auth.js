import { HTTP_STATUS } from '../utils/httpStatus.js';

const deny = (res, status, code, message) => res.status(status).json({ error: { code, message } });

// Автентифікація: Bearer JWT у заголовку Authorization (не cookie – тому CSRF не застосовний).
export function authenticate(tokens, logger) {
  return async (req, res, next) => {
    const [scheme, token] = (req.get('authorization') ?? '').split(' ');
    if (scheme !== 'Bearer' || !token) {
      return deny(res, HTTP_STATUS.UNAUTHORIZED, 'UNAUTHORIZED', 'Bearer token required');
    }
    try {
      req.user = await tokens.verify(token);
      return next();
    } catch (error) {
      logger?.warn({ event: 'auth_invalid_token', requestId: req.id, reason: error.code }, 'Invalid token');
      return deny(res, HTTP_STATUS.UNAUTHORIZED, 'UNAUTHORIZED', 'Invalid or expired token');
    }
  };
}

// Авторизація за роллю (RBAC): доступ лише ролям зі списку, інакше 403 і запис аудиту.
export function requireRole(roles, logger) {
  return (req, res, next) => {
    if (roles.includes(req.user?.role)) return next();
    logger?.warn({
      event: 'rbac_denied', requestId: req.id, userId: req.user?.id, role: req.user?.role,
      route: req.originalUrl.split('?')[0],
    }, 'Access denied by role');
    return deny(res, HTTP_STATUS.FORBIDDEN, 'FORBIDDEN', 'Insufficient role');
  };
}
