import { assertEquals } from "jsr:@std/assert@^1.0.0";
import type { SendResult } from "./fcm.ts";
import { createHandler, type HandlerDeps, secretsMatch } from "./handler.ts";
import type { OrderRecord, Push } from "./messages.ts";

const SECRET = "test-webhook-secret";

const ORDER: OrderRecord = {
  id: "order-42",
  order_no: "A042",
  user_id: "user-1",
  stall_id: "stall-1",
  slot_time: "2026-12-02T05:40:00+00:00",
  status: "placed",
  delay_minutes: 0,
  customer_name: "Somchai",
  cancel_reason: null,
};

function fakeDeps(overrides: Partial<HandlerDeps> = {}) {
  const sent: Array<{ token: string; push: Push }> = [];
  const cleared: string[] = [];
  const deps: HandlerDeps = {
    webhookSecret: SECRET,
    getStallName: () => Promise.resolve("Noodle Corner"),
    getStudentTokens: () => Promise.resolve(["student-token-1"]),
    getStaffTokens: () =>
      Promise.resolve(["staff-token-1", "staff-token-2", "staff-token-1"]),
    clearToken: (token) => {
      cleared.push(token);
      return Promise.resolve();
    },
    sendToToken: (token, push): Promise<SendResult> => {
      sent.push({ token, push });
      return Promise.resolve({ ok: true, unregistered: false, status: 200 });
    },
    ...overrides,
  };
  return { deps, sent, cleared };
}

function request(
  body: unknown,
  { secret = SECRET as string | null, method = "POST" } = {},
) {
  const headers = new Headers({ "content-type": "application/json" });
  if (secret !== null) headers.set("x-webhook-secret", secret);
  return new Request("http://localhost/notify-order", {
    method,
    headers,
    body: method === "GET" ? undefined : (
      typeof body === "string" ? body : JSON.stringify(body)
    ),
  });
}

const insertBody = {
  type: "INSERT",
  table: "orders",
  schema: "public",
  record: ORDER,
  old_record: null,
};

function updateBody(changes: Partial<OrderRecord>, old = ORDER) {
  return {
    type: "UPDATE",
    table: "orders",
    schema: "public",
    record: { ...old, ...changes },
    old_record: old,
  };
}

Deno.test("secretsMatch compares exactly", async () => {
  assertEquals(await secretsMatch("abc", "abc"), true);
  assertEquals(await secretsMatch("abc", "abd"), false);
  assertEquals(await secretsMatch("", "abc"), false);
  assertEquals(await secretsMatch("abc ", "abc"), false);
});

Deno.test("non-POST → 405", async () => {
  const { deps } = fakeDeps();
  const res = await createHandler(deps)(request(null, { method: "GET" }));
  assertEquals(res.status, 405);
  assertEquals(res.headers.get("allow"), "POST");
  await res.body?.cancel();
});

Deno.test("missing or wrong secret → 401, nothing sent", async () => {
  const { deps, sent } = fakeDeps();
  const handler = createHandler(deps);
  for (const secret of [null, "", "wrong"]) {
    const res = await handler(request(insertBody, { secret }));
    assertEquals(res.status, 401);
    await res.body?.cancel();
  }
  assertEquals(sent.length, 0);
});

Deno.test("unset WEBHOOK_SECRET fails closed with 500", async () => {
  const { deps, sent } = fakeDeps({ webhookSecret: undefined });
  const res = await createHandler(deps)(request(insertBody, { secret: "" }));
  assertEquals(res.status, 500);
  await res.body?.cancel();
  assertEquals(sent.length, 0);
});

Deno.test("invalid JSON or payload → 400", async () => {
  const { deps } = fakeDeps();
  const handler = createHandler(deps);
  const a = await handler(request("{not json"));
  assertEquals(a.status, 400);
  await a.body?.cancel();
  const b = await handler(request({ hello: "world" }));
  assertEquals(b.status, 400);
  await b.body?.cancel();
});

Deno.test("INSERT sends to each staff token once", async () => {
  const { deps, sent } = fakeDeps();
  const res = await createHandler(deps)(request(insertBody));
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { sent: 2, failed: 0 });
  assertEquals(sent.map((s) => s.token), ["staff-token-1", "staff-token-2"]);
  assertEquals(sent[0].push.title, "New order #A042");
});

Deno.test("unrelated update → 200 skipped", async () => {
  const { deps, sent } = fakeDeps();
  const res = await createHandler(deps)(
    request(updateBody({ status: "accepted" })),
  );
  assertEquals(await res.json(), {
    sent: 0,
    failed: 0,
    skipped: "status_accepted",
  });
  assertEquals(sent.length, 0);
});

Deno.test("ready looks up the stall name and notifies the student", async () => {
  const { deps, sent } = fakeDeps();
  const res = await createHandler(deps)(
    request(updateBody({ status: "ready" }, { ...ORDER, status: "preparing" })),
  );
  assertEquals(await res.json(), { sent: 1, failed: 0 });
  assertEquals(sent[0].token, "student-token-1");
  assertEquals(
    sent[0].push.body,
    "#A042 is ready at Noodle Corner. Show your QR code at the counter.",
  );
});

Deno.test("student without a token → skipped no_tokens", async () => {
  const { deps } = fakeDeps({ getStudentTokens: () => Promise.resolve([]) });
  const res = await createHandler(deps)(
    request(updateBody({ delay_minutes: 10 })),
  );
  assertEquals(await res.json(), { sent: 0, failed: 0, skipped: "no_tokens" });
});

Deno.test("unregistered tokens are cleared, failures counted", async () => {
  const { deps, cleared } = fakeDeps({
    sendToToken: (token) => {
      if (token === "staff-token-1") {
        return Promise.resolve({
          ok: false,
          unregistered: true,
          status: 404,
          error: "404 UNREGISTERED",
        });
      }
      return Promise.reject(new Error("network down"));
    },
  });
  const res = await createHandler(deps)(request(insertBody));
  assertEquals(await res.json(), { sent: 0, failed: 2 });
  assertEquals(cleared, ["staff-token-1"]);
});

Deno.test("a failing lookup → 500 instead of an unhandled error", async () => {
  const { deps } = fakeDeps({
    getStaffTokens: () => Promise.reject(new Error("db down")),
  });
  const res = await createHandler(deps)(request(insertBody));
  assertEquals(res.status, 500);
  assertEquals(await res.json(), { error: "internal_error" });
});
