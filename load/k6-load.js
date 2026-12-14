// ПЗ № 24. Load Testing: штатне навантаження – 100 одночасних користувачів протягом 1 хвилини.
// Кожен віртуальний користувач, як мобільний клієнт під час старту, перевіряє стан API
// і читає прапорці функцій, потім «думає» 1 с. Пороги – цільові значення KPI K1.
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.BASE_URL || 'http://127.0.0.1:3000';

export const options = {
  scenarios: {
    normal_load: { executor: 'constant-vus', vus: 100, duration: '1m' },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<300'],
    checks: ['rate>0.99'],
  },
  summaryTrendStats: ['avg', 'min', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'],
};

export default function () {
  const ready = http.get(`${BASE}/api/v1/health/ready`, { tags: { name: 'ready' } });
  check(ready, { 'ready is 200': r => r.status === 200 });
  const flags = http.get(`${BASE}/api/v1/features`, { tags: { name: 'features' } });
  check(flags, { 'features is 200': r => r.status === 200 });
  sleep(1);
}
