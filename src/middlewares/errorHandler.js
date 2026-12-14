import { HTTP_STATUS } from '../utils/httpStatus.js';

export function notFound(_req, res) {
  res.status(HTTP_STATUS.NOT_FOUND).json({ error: { code: 'NOT_FOUND', message: 'Route not found' } });
}

export function createErrorHandler(logger, { exposeStack = false } = {}) {
  return (error, req, res, next) => {
    if (res.headersSent) return next(error);
    if (error.type === 'entity.parse.failed') {
      return res.status(HTTP_STATUS.BAD_REQUEST)
        .json({ error: { code: 'INVALID_JSON', message: 'Invalid JSON body' } });
    }
    if (error.type === 'entity.too.large') {
      return res.status(HTTP_STATUS.PAYLOAD_TOO_LARGE)
        .json({ error: { code: 'BODY_TOO_LARGE', message: 'Body exceeds limit' } });
    }
    // CR-05: тип помилки логуємо завжди, стек — лише поза production,
    // щоб секрети не потрапляли в журнали.
    logger.error({
      event: 'unhandled_error',
      requestId: req.id,
      errorName: error.name,
      ...(exposeStack && { stack: error.stack }),
    }, 'Unhandled request error');
    res.status(HTTP_STATUS.INTERNAL_SERVER_ERROR)
      .json({ error: { code: 'INTERNAL_ERROR', message: 'Internal server error' } });
  };
}
