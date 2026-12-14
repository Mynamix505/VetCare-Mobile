// ПЗ № 24. Stress Testing: пошук точки злому (Breakpoint) і перевірка Recovery.
// Сценарій stress: віртуальні користувачі без пауз, ступінчасто 50 → 2000.
// Сценарій recovery: після спаду навантаження 20 користувачів мають отримувати 200 OK
// з нормальною затримкою – сервіс відновлюється без перезапуску.
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE = __ENV.BASE_URL || 'http://127.0.0.1:3000';

export const options = {
  scenarios: {
    stress: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '20s', target: 50 },
        { duration: '30s', target: 50 },
        { duration: '20s', target: 200 },
        { duration: '30s', target: 200 },
        { duration: '20s', target: 500 },
        { duration: '30s', target: 500 },
        { duration: '20s', target: 1000 },
        { duration: '30s', target: 1000 },
        { duration: '20s', target: 2000 },
        { duration: '30s', target: 2000 },
        { duration: '10s', target: 0 },
      ],
      gracefulRampDown: '5s',
    },
    recovery: {
      executor: 'constant-vus',
      vus: 20,
      duration: '40s',
      startTime: '275s',
      exec: 'recovery',
    },
  },
  thresholds: {
    // Точку злому фіксуємо за фактом, тому пороги стрес-сценарію не зупиняють тест.
    'http_req_failed{scenario:stress}': [{ threshold: 'rate<0.01', abortOnFail: false }],
    'http_req_failed{scenario:recovery}': ['rate<0.01'],
    'http_req_duration{scenario:recovery}': ['p(95)<300'],
  },
  summaryTrendStats: ['avg', 'min', 'med', 'p(90)', 'p(95)', 'p(99)', 'max'],
};

export default function () {
  const res = http.get(`${BASE}/api/v1/health/ready`, { tags: { name: 'ready' }, timeout: '10s' });
  check(res, { 'ready is 200': r => r.status === 200 });
}

export function recovery() {
  const res = http.get(`${BASE}/api/v1/health/ready`, { tags: { name: 'ready' } });
  check(res, { 'recovered: 200': r => r.status === 200 });
  sleep(0.5);
}
