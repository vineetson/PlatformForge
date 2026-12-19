import http from 'k6/http';
import { check, sleep } from 'k6';
export const options = {
  stages: [
    { duration: '30s', target: 5 },
    { duration: '1m', target: 20 },
    { duration: '30s', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<300'],
  },
};
export default function () {
  const r = http.get(__ENV.BASE_URL || 'http://localhost:8000/');
  check(r, {'status 200': x => x.status === 200});
  sleep(0.2);
}
