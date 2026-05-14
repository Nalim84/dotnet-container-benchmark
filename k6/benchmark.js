/**
 * k6 Benchmark — Alpine vs Debian
 *
 * Measures:
 *   - Throughput (requests/sec)
 *   - Latency (p50, p90, p95, p99)
 *   - Error rate
 *
 * Usage:
 *   k6 run --env TARGET=alpine k6/benchmark.js
 *   k6 run --env TARGET=debian k6/benchmark.js
 */

import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend, Counter } from 'k6/metrics';

const errorRate    = new Rate('error_rate');
const orderCreated = new Counter('orders_created');
const getLatency   = new Trend('get_orders_latency', true);
const postLatency  = new Trend('post_orders_latency', true);

const TARGET = __ENV.TARGET || 'alpine';
const PORT   = TARGET === 'alpine' ? '8081' : '8082';
const BASE   = `http://host.docker.internal:${PORT}`;

export const options = {
  stages: [
    { duration: '15s', target: 10  },
    { duration: '30s', target: 50  },
    { duration: '60s', target: 100 },
    { duration: '15s', target: 0   },
  ],
  thresholds: {
    http_req_duration: ['p(95)<500'],
    http_req_failed:   ['rate<0.01'],
  },
};

function createOrder() {
  const payload = JSON.stringify({
    customerName: `Customer-${Math.random().toString(36).substring(7)}`,
    totalAmount: parseFloat((Math.random() * 1000 + 1).toFixed(2)),
  });

  const params = { headers: { 'Content-Type': 'application/json' } };
  const start  = Date.now();
  const res    = http.post(`${BASE}/api/orders`, payload, params);
  postLatency.add(Date.now() - start);

  const ok = check(res, {
    'POST 201': (r) => r.status === 201,
  });

  errorRate.add(!ok);
  if (ok) orderCreated.add(1);
}

function getOrders() {
  const start = Date.now();
  const res   = http.get(`${BASE}/api/orders`);
  getLatency.add(Date.now() - start);

  const ok = check(res, {
    'GET 200': (r) => r.status === 200,
  });

  errorRate.add(!ok);
}

export default function () {
  Math.random() < 0.30 ? createOrder() : getOrders();
  sleep(0.1);
}

export function handleSummary(data) {
  const m = data.metrics;

  const summary = {
    target:    TARGET,
    timestamp: new Date().toISOString(),
    requests: {
      total:  m.http_reqs?.values?.count,
      rps:    m.http_reqs?.values?.rate?.toFixed(2),
      failed: m.http_req_failed?.values?.rate?.toFixed(4),
    },
    latency_ms: {
      p50: m.http_req_duration?.values['p(50)']?.toFixed(2),
      p90: m.http_req_duration?.values['p(90)']?.toFixed(2),
      p95: m.http_req_duration?.values['p(95)']?.toFixed(2),
      p99: m.http_req_duration?.values['p(99)']?.toFixed(2),
      max: m.http_req_duration?.values?.max?.toFixed(2),
    },
    orders_created: m.orders_created?.values?.count,
  };

  console.log('\n========================================');
  console.log(`  RESULT — ${TARGET.toUpperCase()}`);
  console.log('========================================');
  console.log(JSON.stringify(summary, null, 2));

  return {
    [`/results/${TARGET}-result.json`]: JSON.stringify(summary, null, 2),
    stdout: JSON.stringify(summary, null, 2),
  };
}
