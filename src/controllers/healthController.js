import { HTTP_STATUS } from '../utils/httpStatus.js';

export function createHealthController(service) {
  return {
    live(_req, res) {
      res.json({ status: 'ok' });
    },
    async ready(_req, res) {
      const result = await service.readiness();
      res.status(result.status === 'ok' ? HTTP_STATUS.OK : HTTP_STATUS.SERVICE_UNAVAILABLE).json(result);
    },
  };
}
