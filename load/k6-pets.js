// ПЗ № 31: GET /api/v1/pets для 500 різних власників (50 VU × 30 с).
// Запускається тричі: без індексу і кешу, з індексом, з індексом і кешем Redis.
import http from 'k6/http';
import { check } from 'k6';
import { Counter } from 'k6/metrics';

const BASE = __ENV.BASE_URL || 'http://127.0.0.1:3000';
const tokens = JSON.parse(open(__ENV.TOKENS));
const cacheHits = new Counter('cache_hits');

export const options = {
  scenarios: { pets: { executor: 'constant-vus', vus: 50, duration: '30s' } },
  summaryTrendStats: ['avg', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'],
};

export default function () {
  const token = tokens[(__VU * 7919 + __ITER) % tokens.length];
  const res = http.get(`${BASE}/api/v1/pets`, { headers: { Authorization: `Bearer ${token}` } });
  check(res, { 'pets 200': r => r.status === 200 });
  if (res.headers['X-Cache'] === 'HIT') cacheHits.add(1);
}
