import { assertEquals } from "jsr:@std/assert@^1.0.0";
import {
  buildPushes,
  detectKind,
  formatBangkokTime,
  needsStallName,
  type OrderRecord,
  parseWebhookPayload,
  type WebhookPayload,
} from "./messages.ts";

const ORDER_ID = "6f1c2a4e-0000-4000-8000-000000000042";

function order(overrides: Partial<OrderRecord> = {}): OrderRecord {
  return {
    id: ORDER_ID,
    order_no: "A042",
    user_id: "user-1",
    stall_id: "stall-1",
    slot_id: "slot-1",
    // 12:40 in Bangkok.
    slot_time: "2026-12-02T05:40:00+00:00",
    status: "placed",
    note: null,
    total_cents: 6500,
    delay_minutes: 0,
    ready_at: null,
    customer_name: "Somchai",
    cancel_reason: null,
    created_at: "2026-12-02T04:00:00+00:00",
    updated_at: "2026-12-02T04:00:00+00:00",
    ...overrides,
  };
}

function insert(record: OrderRecord): WebhookPayload {
  return {
    type: "INSERT",
    table: "orders",
    schema: "public",
    record,
    old_record: null,
  };
}

function update(
  old: OrderRecord,
  changes: Partial<OrderRecord>,
): WebhookPayload {
  return {
    type: "UPDATE",
    table: "orders",
    schema: "public",
    record: { ...old, ...changes },
    old_record: old,
  };
}

const STALL = { stallName: "Noodle Corner" };

// ------------------------------------------------------------ time format

Deno.test("formatBangkokTime converts UTC to Bangkok HH:mm", () => {
  assertEquals(formatBangkokTime("2026-12-02T05:40:00+00:00"), "12:40");
  assertEquals(formatBangkokTime("2026-12-02T05:40:00Z"), "12:40");
  assertEquals(formatBangkokTime("2026-12-02T12:40:00+07:00"), "12:40");
  assertEquals(formatBangkokTime("2026-12-02T01:05:00.123456+00:00"), "08:05");
});

Deno.test("formatBangkokTime adds minutes and wraps past midnight", () => {
  assertEquals(formatBangkokTime("2026-12-02T05:40:00Z", 15), "12:55");
  // 23:50 Bangkok + 15 → 00:05 the next day.
  assertEquals(formatBangkokTime("2026-12-02T16:50:00Z", 15), "00:05");
});

Deno.test("formatBangkokTime returns null for garbage", () => {
  assertEquals(formatBangkokTime("not a date"), null);
});

// ------------------------------------------------------------ new order

Deno.test("INSERT sends a new-order push to staff", () => {
  const pushes = buildPushes(insert(order()), STALL);
  assertEquals(pushes, [{
    audience: "staff",
    title: "New order #A042",
    body: "Pickup 12:40 · Somchai",
    data: {
      order_id: ORDER_ID,
      order_no: "A042",
      kind: "new_order",
      route: `/staff/board/orders/${ORDER_ID}`,
    },
  }]);
});

Deno.test("INSERT without a customer name says 'A student'", () => {
  for (const customer_name of [null, undefined, "", "   "]) {
    const [push] = buildPushes(insert(order({ customer_name })), STALL);
    assertEquals(push.body, "Pickup 12:40 · A student");
  }
});

Deno.test("new-order push does not need the stall name", () => {
  assertEquals(needsStallName("new_order"), false);
  assertEquals(buildPushes(insert(order()), {}).length, 1);
});

// ------------------------------------------------------------ ready

Deno.test("status → ready notifies the student", () => {
  const old = order({ status: "preparing" });
  const pushes = buildPushes(update(old, { status: "ready" }), STALL);
  assertEquals(pushes, [{
    audience: "student",
    title: "Your order is ready",
    body: "#A042 is ready at Noodle Corner. Show your QR code at the counter.",
    data: {
      order_id: ORDER_ID,
      order_no: "A042",
      kind: "ready",
      route: `/s/orders/${ORDER_ID}`,
    },
  }]);
  assertEquals(needsStallName("ready"), true);
});

Deno.test("ready falls back when the stall name is unknown", () => {
  const old = order({ status: "preparing" });
  const [push] = buildPushes(update(old, { status: "ready" }), {
    stallName: null,
  });
  assertEquals(
    push.body,
    "#A042 is ready at the stall. Show your QR code at the counter.",
  );
});

// ------------------------------------------------------------ delay

Deno.test("delay increase notifies the student with the new Bangkok time", () => {
  const old = order({ status: "preparing", delay_minutes: 5 });
  const pushes = buildPushes(update(old, { delay_minutes: 15 }), STALL);
  assertEquals(pushes, [{
    audience: "student",
    title: "Your order is delayed",
    body: "#A042 will be ready at 12:55 (+10 min).",
    data: {
      order_id: ORDER_ID,
      order_no: "A042",
      kind: "delayed",
      route: `/s/orders/${ORDER_ID}`,
    },
  }]);
});

Deno.test("first delay from zero", () => {
  const old = order({ status: "accepted", delay_minutes: 0 });
  const [push] = buildPushes(update(old, { delay_minutes: 10 }), STALL);
  assertEquals(push.body, "#A042 will be ready at 12:50 (+10 min).");
});

Deno.test("delay that crosses midnight UTC uses the Bangkok date's time", () => {
  // 23:50 UTC = 06:50 Bangkok; +15 → 00:05 UTC the next day = 07:05.
  const old = order({
    slot_time: "2026-12-01T23:50:00+00:00",
    status: "placed",
    delay_minutes: 0,
  });
  const [push] = buildPushes(update(old, { delay_minutes: 15 }), STALL);
  assertEquals(push.body, "#A042 will be ready at 07:05 (+15 min).");
});

Deno.test("delay that crosses midnight in Bangkok", () => {
  const old = order({
    slot_time: "2026-12-02T16:50:00+00:00", // 23:50 Bangkok
    status: "preparing",
    delay_minutes: 5,
  });
  const [push] = buildPushes(update(old, { delay_minutes: 20 }), STALL);
  assertEquals(push.body, "#A042 will be ready at 00:10 (+15 min).");
});

Deno.test("delay decrease or same delay sends nothing", () => {
  const old = order({ status: "preparing", delay_minutes: 15 });
  assertEquals(buildPushes(update(old, { delay_minutes: 10 }), STALL), []);
  assertEquals(buildPushes(update(old, { delay_minutes: 15 }), STALL), []);
});

Deno.test("delay on an order that is no longer active sends nothing", () => {
  const old = order({ status: "collected", delay_minutes: 0 });
  const payload = update(old, { delay_minutes: 10 });
  assertEquals(buildPushes(payload, STALL), []);
  assertEquals(detectKind(payload), { skip: "delay_on_inactive_order" });
});

// ------------------------------------------------------------ cancelled

Deno.test("status → cancelled with a reason", () => {
  const old = order({ status: "accepted" });
  const pushes = buildPushes(
    update(old, { status: "cancelled", cancel_reason: "Out of noodles" }),
    STALL,
  );
  assertEquals(pushes, [{
    audience: "student",
    title: "Your order was cancelled",
    body: "#A042 at Noodle Corner: Out of noodles",
    data: {
      order_id: ORDER_ID,
      order_no: "A042",
      kind: "cancelled",
      route: `/s/orders/${ORDER_ID}`,
    },
  }]);
});

Deno.test("status → cancelled without a reason", () => {
  const old = order({ status: "placed" });
  for (const cancel_reason of [null, "", "  "]) {
    const [push] = buildPushes(
      update(old, { status: "cancelled", cancel_reason }),
      STALL,
    );
    assertEquals(push.body, "#A042 at Noodle Corner was cancelled.");
  }
});

Deno.test("a student's own cancel sends no push", () => {
  const old = order({ status: "placed" });
  const payload = update(old, {
    status: "cancelled",
    cancel_reason: "Cancelled by student",
  });
  assertEquals(buildPushes(payload, STALL), []);
  assertEquals(detectKind(payload), { skip: "cancelled_by_student" });
});

// ------------------------------------------------------------ no push

Deno.test("unrelated status changes send nothing", () => {
  const cases: Array<[OrderRecord["status"], OrderRecord["status"]]> = [
    ["placed", "accepted"],
    ["accepted", "preparing"],
    ["ready", "collected"],
    ["ready", "no_show"],
  ];
  for (const [from, to] of cases) {
    const payload = update(order({ status: from }), { status: to });
    assertEquals(buildPushes(payload, STALL), [], `${from} → ${to}`);
    assertEquals(detectKind(payload), { skip: `status_${to}` });
  }
});

Deno.test("a note-only change sends nothing", () => {
  const payload = update(order({ status: "accepted" }), { note: "No chilli" });
  assertEquals(buildPushes(payload, STALL), []);
  assertEquals(detectKind(payload), { skip: "no_relevant_change" });
});

Deno.test("DELETE sends nothing", () => {
  const payload: WebhookPayload = {
    type: "DELETE",
    table: "orders",
    schema: "public",
    record: null,
    old_record: order(),
  };
  assertEquals(buildPushes(payload, STALL), []);
  assertEquals(detectKind(payload), { skip: "delete" });
});

Deno.test("another table sends nothing", () => {
  const payload = { ...insert(order()), table: "slots" };
  assertEquals(buildPushes(payload, STALL), []);
  assertEquals(detectKind(payload), { skip: "not_orders_table" });
});

Deno.test("UPDATE without old_record sends nothing", () => {
  const payload: WebhookPayload = {
    ...update(order(), { status: "ready" }),
    old_record: null,
  };
  assertEquals(detectKind(payload), { skip: "missing_old_record" });
});

// ------------------------------------------------------------ combined

Deno.test("ready wins over a delay in the same update", () => {
  const old = order({ status: "preparing", delay_minutes: 0 });
  const pushes = buildPushes(
    update(old, { status: "ready", delay_minutes: 10 }),
    STALL,
  );
  assertEquals(pushes.length, 1);
  assertEquals(pushes[0].data.kind, "ready");
  assertEquals(pushes[0].title, "Your order is ready");
});

Deno.test("cancelled wins over a delay in the same update", () => {
  const old = order({ status: "preparing", delay_minutes: 0 });
  const pushes = buildPushes(
    update(old, {
      status: "cancelled",
      cancel_reason: "Closing early",
      delay_minutes: 10,
    }),
    STALL,
  );
  assertEquals(pushes.map((p) => p.data.kind), ["cancelled"]);
});

Deno.test("delay alongside a move to another active status is still sent", () => {
  const old = order({ status: "accepted", delay_minutes: 0 });
  const pushes = buildPushes(
    update(old, { status: "preparing", delay_minutes: 5 }),
    STALL,
  );
  assertEquals(pushes.map((p) => p.data.kind), ["delayed"]);
});

// ------------------------------------------------------------ data

Deno.test("data payload values are all strings with the right routes", () => {
  const all = [
    ...buildPushes(insert(order()), STALL),
    ...buildPushes(
      update(order({ status: "preparing" }), { status: "ready" }),
      STALL,
    ),
    ...buildPushes(
      update(order({ status: "preparing" }), { delay_minutes: 5 }),
      STALL,
    ),
    ...buildPushes(
      update(order(), { status: "cancelled", cancel_reason: "x" }),
      STALL,
    ),
  ];
  assertEquals(all.map((p) => [p.audience, p.data.kind, p.data.route]), [
    ["staff", "new_order", `/staff/board/orders/${ORDER_ID}`],
    ["student", "ready", `/s/orders/${ORDER_ID}`],
    ["student", "delayed", `/s/orders/${ORDER_ID}`],
    ["student", "cancelled", `/s/orders/${ORDER_ID}`],
  ]);
  for (const push of all) {
    for (const value of Object.values(push.data)) {
      assertEquals(typeof value, "string");
    }
    assertEquals(push.data.order_id, ORDER_ID);
    assertEquals(push.data.order_no, "A042");
  }
});

// ------------------------------------------------------------ parsing

Deno.test("parseWebhookPayload accepts webhook bodies and rejects junk", () => {
  const body = JSON.parse(JSON.stringify(insert(order())));
  assertEquals(parseWebhookPayload(body)?.record?.order_no, "A042");
  assertEquals(parseWebhookPayload(null), null);
  assertEquals(parseWebhookPayload([]), null);
  assertEquals(
    parseWebhookPayload({ type: "TRUNCATE", table: "orders" }),
    null,
  );
  // A record missing required columns is treated as absent.
  const partial = parseWebhookPayload({
    type: "INSERT",
    table: "orders",
    schema: "public",
    record: { id: "x" },
    old_record: null,
  });
  assertEquals(partial?.record, null);
  assertEquals(detectKind(partial!), { skip: "missing_record" });
});
