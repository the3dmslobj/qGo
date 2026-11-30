import {
  assert,
  assertEquals,
  assertMatch,
  assertRejects,
  assertThrows,
} from "jsr:@std/assert@^1.0.0";
import {
  buildFcmMessage,
  createFcmClient,
  FCM_SCOPE,
  type FetchFn,
  isTokenRejected,
  JWT_BEARER_GRANT,
  parseServiceAccount,
  redactToken,
  type ServiceAccount,
  TOKEN_URL,
} from "./fcm.ts";
import type { Push } from "./messages.ts";

const FCM_URL = "https://fcm.googleapis.com/v1/projects/qgo-test/messages:send";

const PUSH: Push = {
  audience: "student",
  title: "Your order is ready",
  body: "#A042 is ready at Noodle Corner. Show your QR code at the counter.",
  data: {
    order_id: "order-42",
    order_no: "A042",
    kind: "ready",
    route: "/s/orders/order-42",
  },
};

// ------------------------------------------------------------ helpers

function toBase64(bytes: Uint8Array): string {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary);
}

function fromBase64Url(s: string): Uint8Array<ArrayBuffer> {
  const b64 = s.replace(/-/g, "+").replace(/_/g, "/");
  const binary = atob(b64 + "=".repeat((4 - (b64.length % 4)) % 4));
  const out = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) out[i] = binary.charCodeAt(i);
  return out;
}

/** A throwaway RSA key pair; the private half exported as a PKCS8 PEM. */
async function testKeys(): Promise<{ pem: string; publicKey: CryptoKey }> {
  const pair = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: "SHA-256",
    },
    true,
    ["sign", "verify"],
  );
  const pkcs8 = new Uint8Array(
    await crypto.subtle.exportKey("pkcs8", pair.privateKey),
  );
  const lines = toBase64(pkcs8).match(/.{1,64}/g)!.join("\n");
  const pem =
    `-----BEGIN PRIVATE KEY-----\n${lines}\n-----END PRIVATE KEY-----\n`;
  return { pem, publicKey: pair.publicKey };
}

const keys = await testKeys();

function serviceAccount(): ServiceAccount {
  return {
    project_id: "qgo-test",
    client_email: "push@qgo-test.iam.gserviceaccount.com",
    private_key: keys.pem,
  };
}

interface Call {
  url: string;
  init: RequestInit;
}

type Route = (call: Call) => Response | Promise<Response>;

function fakeFetch(routes: { token?: Route; fcm?: Route }) {
  const calls: Call[] = [];
  let tokenCount = 0;
  const fetchFn: FetchFn = (input, init = {}) => {
    const url = String(input);
    const call = { url, init };
    calls.push(call);
    if (url === TOKEN_URL) {
      tokenCount++;
      return Promise.resolve(
        routes.token?.(call) ??
          Response.json({
            access_token: `ya29.token-${tokenCount}`,
            expires_in: 3600,
            token_type: "Bearer",
          }),
      );
    }
    if (url === FCM_URL) {
      return Promise.resolve(
        routes.fcm?.(call) ??
          Response.json({ name: "projects/qgo-test/messages/1" }),
      );
    }
    return Promise.resolve(new Response("unexpected url", { status: 599 }));
  };
  return {
    fetchFn,
    calls,
    tokenCalls: () => calls.filter((c) => c.url === TOKEN_URL),
    fcmCalls: () => calls.filter((c) => c.url === FCM_URL),
  };
}

function fcmError(
  status: number,
  errorStatus: string,
  message: string,
  extraDetails: unknown[] = [],
  errorCode?: string,
) {
  return Response.json({
    error: {
      code: status,
      message,
      status: errorStatus,
      details: [
        ...(errorCode
          ? [{
            "@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError",
            errorCode,
          }]
          : []),
        ...extraDetails,
      ],
    },
  }, { status });
}

// ------------------------------------------------------------ access token

Deno.test("token request is a signed JWT-bearer POST", async () => {
  const fake = fakeFetch({});
  const nowMs = Date.UTC(2026, 11, 2, 5, 0, 0);
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
    now: () => nowMs,
  });

  assertEquals(await client.getAccessToken(), "ya29.token-1");

  const [call] = fake.tokenCalls();
  assertEquals(call.init.method, "POST");
  assertEquals(
    new Headers(call.init.headers).get("content-type"),
    "application/x-www-form-urlencoded",
  );
  const form = new URLSearchParams(String(call.init.body));
  assertEquals(form.get("grant_type"), JWT_BEARER_GRANT);

  const jwt = form.get("assertion")!;
  const [h, c, s] = jwt.split(".");
  assert(s, "JWT has three parts");
  const header = JSON.parse(new TextDecoder().decode(fromBase64Url(h)));
  const claims = JSON.parse(new TextDecoder().decode(fromBase64Url(c)));
  assertEquals(header, { alg: "RS256", typ: "JWT" });
  assertEquals(claims, {
    iss: "push@qgo-test.iam.gserviceaccount.com",
    scope: FCM_SCOPE,
    aud: TOKEN_URL,
    iat: nowMs / 1000,
    exp: nowMs / 1000 + 3600,
  });

  const valid = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    keys.publicKey,
    fromBase64Url(s),
    new TextEncoder().encode(`${h}.${c}`),
  );
  assert(valid, "signature verifies with the public key");
});

Deno.test("access token is cached until shortly before expiry", async () => {
  const fake = fakeFetch({});
  let nowMs = Date.UTC(2026, 11, 2, 5, 0, 0);
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
    now: () => nowMs,
  });

  assertEquals(await client.getAccessToken(), "ya29.token-1");
  nowMs += 50 * 60 * 1000; // 50 min later: still cached.
  assertEquals(await client.getAccessToken(), "ya29.token-1");
  await client.sendToToken("device-token-1", PUSH);
  await client.sendToToken("device-token-2", PUSH);
  assertEquals(fake.tokenCalls().length, 1);

  nowMs += 6 * 60 * 1000; // 56 min: inside the 5-minute margin → refresh.
  assertEquals(await client.getAccessToken(), "ya29.token-2");
  assertEquals(fake.tokenCalls().length, 2);
});

Deno.test("concurrent sends share one token request", async () => {
  const fake = fakeFetch({});
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
  });
  const results = await Promise.all(
    ["a-token-111", "b-token-222", "c-token-333"].map((t) =>
      client.sendToToken(t, PUSH)
    ),
  );
  assert(results.every((r) => r.ok));
  assertEquals(fake.tokenCalls().length, 1);
  assertEquals(fake.fcmCalls().length, 3);
});

Deno.test("a failed token request throws and is not cached", async () => {
  let fail = true;
  const fake = fakeFetch({
    token: () =>
      fail
        ? Response.json({
          error: "invalid_grant",
          error_description: "Invalid JWT Signature.",
        }, { status: 400 })
        : Response.json({ access_token: "ya29.ok", expires_in: 3600 }),
  });
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
  });
  await assertRejects(
    () => client.getAccessToken(),
    Error,
    "Invalid JWT Signature.",
  );
  fail = false;
  assertEquals(await client.getAccessToken(), "ya29.ok");
});

// ------------------------------------------------------------ send

Deno.test("send builds the HTTP v1 request", async () => {
  const fake = fakeFetch({});
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
  });

  const result = await client.sendToToken("device-token-xyz", PUSH);
  assertEquals(result, { ok: true, unregistered: false, status: 200 });

  const [call] = fake.fcmCalls();
  assertEquals(call.url, FCM_URL);
  assertEquals(call.init.method, "POST");
  const headers = new Headers(call.init.headers);
  assertEquals(headers.get("authorization"), "Bearer ya29.token-1");
  assertEquals(headers.get("content-type"), "application/json");

  const body = JSON.parse(String(call.init.body));
  assertEquals(body, {
    message: {
      token: "device-token-xyz",
      notification: { title: PUSH.title, body: PUSH.body },
      data: {
        order_id: "order-42",
        order_no: "A042",
        kind: "ready",
        route: "/s/orders/order-42",
      },
      android: {
        priority: "high",
        notification: { channel_id: "orders", sound: "default" },
      },
      apns: { payload: { aps: { sound: "default" } } },
    },
  });
});

Deno.test("buildFcmMessage stringifies every data value", () => {
  const push = {
    ...PUSH,
    data: { ...PUSH.data, extra: 7 as unknown as string },
  };
  const { message } = buildFcmMessage("t", push);
  for (const value of Object.values(message.data)) {
    assertEquals(typeof value, "string");
  }
  assertEquals(message.data.extra, "7");
});

Deno.test("404 UNREGISTERED → unregistered: true", async () => {
  const fake = fakeFetch({
    fcm: () =>
      fcmError(
        404,
        "NOT_FOUND",
        "Requested entity was not found.",
        [],
        "UNREGISTERED",
      ),
  });
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
  });
  const result = await client.sendToToken("stale-token-123", PUSH);
  assertEquals(result.ok, false);
  assertEquals(result.unregistered, true);
  assertEquals(result.status, 404);
  assertMatch(result.error!, /UNREGISTERED/);
  assert(!result.error!.includes("stale-token-123"));
});

Deno.test("400 invalid registration token → unregistered: true", async () => {
  const fake = fakeFetch({
    fcm: () =>
      fcmError(
        400,
        "INVALID_ARGUMENT",
        "The registration token is not a valid FCM registration token",
        [],
        "INVALID_ARGUMENT",
      ),
  });
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
  });
  const result = await client.sendToToken("garbage", PUSH);
  assertEquals(result.unregistered, true);
});

Deno.test("errors that aren't about the token keep it", async () => {
  // Bad payload field.
  assertEquals(
    isTokenRejected(400, {
      error: {
        status: "INVALID_ARGUMENT",
        message: "Invalid value at 'message.data[0].value'",
        details: [{
          "@type": "type.googleapis.com/google.rpc.BadRequest",
          fieldViolations: [{ field: "message.data[0].value" }],
        }],
      },
    }),
    false,
  );
  // Token field violation counts as the token.
  assertEquals(
    isTokenRejected(400, {
      error: {
        status: "INVALID_ARGUMENT",
        message: "Request contains an invalid argument.",
        details: [{
          "@type": "type.googleapis.com/google.rpc.BadRequest",
          fieldViolations: [{ field: "message.token" }],
        }],
      },
    }),
    true,
  );
  // A bare 404 (e.g. wrong project id) must not wipe tokens.
  assertEquals(
    isTokenRejected(404, { error: { status: "NOT_FOUND", message: "x" } }),
    false,
  );
  assertEquals(isTokenRejected(500, null), false);
  assertEquals(isTokenRejected(403, null), false);

  const fake = fakeFetch({
    fcm: () => fcmError(503, "UNAVAILABLE", "try later", [], "UNAVAILABLE"),
  });
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
  });
  const result = await client.sendToToken("good-token-1", PUSH);
  assertEquals(result, {
    ok: false,
    unregistered: false,
    status: 503,
    error: "503 UNAVAILABLE: try later",
  });
});

Deno.test("401 from FCM refreshes the access token and retries once", async () => {
  let fcmCount = 0;
  const fake = fakeFetch({
    fcm: () =>
      ++fcmCount === 1
        ? fcmError(401, "UNAUTHENTICATED", "Request had invalid credentials.")
        : Response.json({ name: "projects/qgo-test/messages/2" }),
  });
  const client = createFcmClient({
    serviceAccount: serviceAccount(),
    fetch: fake.fetchFn,
  });
  const result = await client.sendToToken("device-token-1", PUSH);
  assertEquals(result.ok, true);
  assertEquals(fake.tokenCalls().length, 2);
  const auths = fake.fcmCalls().map((c) =>
    new Headers(c.init.headers).get("authorization")
  );
  assertEquals(auths, ["Bearer ya29.token-1", "Bearer ya29.token-2"]);
});

// ------------------------------------------------------------ config

Deno.test("parseServiceAccount reads the JSON and unescapes \\n", () => {
  const raw = JSON.stringify({
    type: "service_account",
    project_id: "p",
    client_email: "e@p.iam.gserviceaccount.com",
    private_key:
      "-----BEGIN PRIVATE KEY-----\\nAAAA\\n-----END PRIVATE KEY-----\\n",
  });
  const sa = parseServiceAccount(raw);
  assertEquals(sa.project_id, "p");
  assertEquals(
    sa.private_key,
    "-----BEGIN PRIVATE KEY-----\nAAAA\n-----END PRIVATE KEY-----\n",
  );
});

Deno.test("parseServiceAccount errors never echo the secret", () => {
  assertThrows(() => parseServiceAccount(undefined), Error, "not set");
  const err = assertThrows(
    () => parseServiceAccount("{oops super-secret-value"),
    Error,
    "not valid JSON",
  );
  assert(!err.message.includes("super-secret-value"));
  assertThrows(
    () => parseServiceAccount(JSON.stringify({ project_id: "p" })),
    Error,
    "missing client_email",
  );
});

Deno.test("redactToken keeps only a short prefix", () => {
  const token = "fcm-device-token-abcdefghijklmnopqrstuvwxyz";
  const redacted = redactToken(token);
  assert(!redacted.includes("abcdefghijklmnop"));
  assertEquals(redacted.startsWith("fcm-de"), true);
  assertEquals(redactToken("short"), "***");
});
