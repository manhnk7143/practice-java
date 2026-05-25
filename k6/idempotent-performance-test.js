// run: docker run --rm -i -e BASE_URL=http://host.docker.internal:1001 grafana/k6 run - < k6/idempotent-performance-test.js 2>&1
import http from "k6/http";
import { check, group, sleep } from "k6";
import { Counter, Rate, Trend } from "k6/metrics";
import { uuidv4 } from "https://jslib.k6.io/k6-utils/1.4.0/index.js";

// ─── Custom metrics ───────────────────────────────────────────────────────────
const successRate = new Rate("success_rate");
const idempotentHitRate = new Rate("idempotent_hit_rate"); // same key reused
const duplicateRequests = new Counter("duplicate_requests");
const firstTimeRequests = new Counter("first_time_requests");
const responseTrend = new Trend("response_time_ms", true);

// ─── Config ───────────────────────────────────────────────────────────────────
const BASE_URL = __ENV.BASE_URL || "http://localhost:8080";
const ENDPOINT = `${BASE_URL}/test/ms-partten/idempotent`;

// ─── Load stages ──────────────────────────────────────────────────────────────
export const options = {
  scenarios: {
    // Scenario 1: ramp-up bình thường
    ramp_up: {
      executor: "ramping-vus",
      startVUs: 0,
      stages: [
        { duration: "30s", target: 20 },  // warm-up
        { duration: "1m",  target: 50 },  // sustain
        { duration: "30s", target: 100 }, // stress
        { duration: "30s", target: 0 },   // ramp-down
      ],
      gracefulRampDown: "10s",
      tags: { scenario: "ramp_up" },
    },

    // Scenario 2: test idempotency — nhiều VU cùng gửi 1 idempotent key
    idempotency_concurrent: {
      executor: "shared-iterations",
      vus: 20,
      iterations: 200,
      maxDuration: "1m",
      startTime: "2m30s", // bắt đầu sau ramp_up kết thúc
      tags: { scenario: "idempotency" },
    },

    // Scenario 3: spike test
    spike: {
      executor: "ramping-arrival-rate",
      startRate: 10,
      timeUnit: "1s",
      preAllocatedVUs: 50,
      maxVUs: 200,
      stages: [
        { duration: "10s", target: 10 },
        { duration: "10s", target: 100 }, // spike
        { duration: "20s", target: 10 },  // recover
      ],
      startTime: "4m",
      tags: { scenario: "spike" },
    },
  },

  thresholds: {
    http_req_duration:        ["p(95)<500", "p(99)<1000"],
    http_req_failed:          ["rate<0.05"],   // < 5% lỗi
    success_rate:             ["rate>0.95"],
    response_time_ms:         ["p(90)<400"],
  },
};

// ─── Helpers ──────────────────────────────────────────────────────────────────
function makePayload(orderId, amount) {
  return JSON.stringify({ orderId, amountMock: amount });
}

const HEADERS = {
  "Content-Type": "application/json",
  Accept: "application/json",
};

function buildParams(idempotentKey, extraTags = {}) {
  return {
    headers: { ...HEADERS, "Idempotent-Key": idempotentKey },
    tags: extraTags,
  };
}

// ─── Shared key dùng cho idempotency scenario ─────────────────────────────────
// Tất cả VU trong scenario idempotency_concurrent dùng chung key này
const SHARED_IDEMPOTENT_KEY = uuidv4();

// ─── Default function (dùng cho ramp_up và spike) ─────────────────────────────
export default function () {
  const scenario = __ENV.K6_SCENARIO || "default";

  if (scenario === "idempotency") {
    runIdempotencyTest();
  } else {
    runNormalTest();
  }
}

// Scenario: mỗi VU dùng key riêng → mọi request đều là lần đầu
function runNormalTest() {
  group("normal_request", () => {
    const idempotentKey = uuidv4();
    const orderId = `ORDER-${Date.now()}-${__VU}`;
    const payload = makePayload(orderId, Math.random() * 1000);
    const params = buildParams(idempotentKey, { type: "first_time" });

    const res = http.post(ENDPOINT, payload, params);
    const ok = check(res, {
      "status is 200": (r) => r.status === 200,
      "body is OK":    (r) => r.body && r.body.includes("OK"),
    });

    successRate.add(ok);
    firstTimeRequests.add(1);
    responseTrend.add(res.timings.duration);

    if (!ok) {
      console.error(`[VU ${__VU}] FAIL status=${res.status} body=${res.body}`);
    }

    sleep(Math.random() * 0.5 + 0.1); // 100–600ms think time
  });
}

// Scenario: nhiều VU cùng gửi idempotent key giống nhau
// Mục tiêu: kiểm tra hệ thống không xử lý 2 lần và trả về kết quả nhất quán
function runIdempotencyTest() {
  group("idempotency_test", () => {
    // 70% dùng shared key (duplicate), 30% dùng key mới (unique)
    const isDuplicate = Math.random() < 0.7;
    const idempotentKey = isDuplicate ? SHARED_IDEMPOTENT_KEY : uuidv4();
    const orderId = isDuplicate
      ? "ORDER-IDEMPOTENT-FIXED"
      : `ORDER-UNIQUE-${Date.now()}-${__VU}`;

    const payload = makePayload(orderId, 999.99);
    const params = buildParams(idempotentKey, { type: isDuplicate ? "duplicate" : "unique" });

    const res = http.post(ENDPOINT, payload, params);

    // Server có thể trả 200 (first time hoặc cached) hoặc 409/4xx nếu conflict
    const ok = check(res, {
      "status 200 or 409": (r) => r.status === 200 || r.status === 409,
      "response not empty": (r) => r.body !== null && r.body !== "",
    });

    successRate.add(ok);
    responseTrend.add(res.timings.duration);

    if (isDuplicate) {
      duplicateRequests.add(1);
      idempotentHitRate.add(res.status === 200);
    } else {
      firstTimeRequests.add(1);
    }

    sleep(Math.random() * 0.3);
  });
}

// ─── Setup: warmup check ───────────────────────────────────────────────────────
export function setup() {
  console.log(`Target: ${ENDPOINT}`);
  const res = http.post(
    ENDPOINT,
    makePayload("ORDER-WARMUP", 1.0),
    buildParams(uuidv4())
  );
  if (res.status === 0) {
    throw new Error(`Server unreachable at ${ENDPOINT}. Hãy khởi động Spring Boot trước.`);
  }
  console.log(`Warmup response: status=${res.status}`);
}

// ─── Teardown: in tóm tắt ─────────────────────────────────────────────────────
export function teardown(data) {
  console.log("=== Test hoàn thành ===");
}
