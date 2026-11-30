// HTTP handler for notify-order with every side effect injected, so the
// whole request flow is testable. index.ts wires in Supabase and FCM.

import type { SendResult } from "./fcm.ts";
import { redactToken } from "./fcm.ts";
import {
  buildPushes,
  detectKind,
  needsStallName,
  parseWebhookPayload,
  type Push,
} from "./messages.ts";

export interface HandlerDeps {
  /** Expected value of the x-webhook-secret header. */
  webhookSecret: string | undefined;
  getStallName(stallId: string): Promise<string | null>;
  getStudentTokens(userId: string): Promise<string[]>;
  getStaffTokens(stallId: string): Promise<string[]>;
  clearToken(token: string): Promise<void>;
  sendToToken(token: string, push: Push): Promise<SendResult>;
}

export interface NotifyResult {
  sent: number;
  failed: number;
  skipped?: string;
}

function json(body: unknown, status = 200, headers: HeadersInit = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", ...headers },
  });
}

/** Constant-time string comparison (compares SHA-256 digests). */
export async function secretsMatch(
  given: string,
  expected: string,
): Promise<boolean> {
  const enc = new TextEncoder();
  const [a, b] = await Promise.all([
    crypto.subtle.digest("SHA-256", enc.encode(given)),
    crypto.subtle.digest("SHA-256", enc.encode(expected)),
  ]);
  const x = new Uint8Array(a);
  const y = new Uint8Array(b);
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

async function deliver(
  deps: HandlerDeps,
  push: Push,
  tokens: string[],
): Promise<{ sent: number; failed: number }> {
  let sent = 0;
  let failed = 0;
  const results = await Promise.allSettled(
    tokens.map((token) => deps.sendToToken(token, push)),
  );
  for (let i = 0; i < results.length; i++) {
    const token = tokens[i];
    const r = results[i];
    if (r.status === "fulfilled" && r.value.ok) {
      sent++;
      continue;
    }
    failed++;
    if (r.status === "rejected") {
      console.error(
        `notify-order: send to ${redactToken(token)} threw:`,
        (r.reason as Error)?.message ?? String(r.reason),
      );
      continue;
    }
    console.error(
      `notify-order: FCM rejected ${push.data.kind} for ${
        redactToken(token)
      }: ${r.value.error ?? r.value.status}`,
    );
    if (r.value.unregistered) {
      try {
        await deps.clearToken(token);
      } catch (e) {
        console.error(
          `notify-order: could not clear ${redactToken(token)}:`,
          (e as Error)?.message ?? String(e),
        );
      }
    }
  }
  return { sent, failed };
}

export function createHandler(
  deps: HandlerDeps,
): (req: Request) => Promise<Response> {
  return async (req) => {
    try {
      if (req.method !== "POST") {
        return json({ error: "method_not_allowed" }, 405, { allow: "POST" });
      }
      if (!deps.webhookSecret) {
        console.error("notify-order: WEBHOOK_SECRET is not set");
        return json({ error: "not_configured" }, 500);
      }
      const given = req.headers.get("x-webhook-secret") ?? "";
      if (!(await secretsMatch(given, deps.webhookSecret))) {
        return json({ error: "unauthorized" }, 401);
      }

      let raw: unknown;
      try {
        raw = await req.json();
      } catch {
        return json({ error: "invalid_json" }, 400);
      }
      const payload = parseWebhookPayload(raw);
      if (!payload) return json({ error: "invalid_payload" }, 400);

      const decision = detectKind(payload);
      if ("skip" in decision) {
        return json(
          { sent: 0, failed: 0, skipped: decision.skip } satisfies NotifyResult,
        );
      }

      const record = payload.record!;
      const stallName = needsStallName(decision.kind)
        ? await deps.getStallName(record.stall_id)
        : null;
      const pushes = buildPushes(payload, { stallName });

      const result: NotifyResult = { sent: 0, failed: 0 };
      let anyRecipient = false;
      for (const push of pushes) {
        const tokens = push.audience === "staff"
          ? await deps.getStaffTokens(record.stall_id)
          : await deps.getStudentTokens(record.user_id);
        const unique = [...new Set(tokens.filter((t) => t && t.trim()))];
        if (unique.length === 0) continue;
        anyRecipient = true;
        const { sent, failed } = await deliver(deps, push, unique);
        result.sent += sent;
        result.failed += failed;
      }
      if (!anyRecipient) result.skipped = "no_tokens";
      return json(result);
    } catch (e) {
      console.error(
        "notify-order: unhandled error:",
        (e as Error)?.message ?? String(e),
      );
      return json({ error: "internal_error" }, 500);
    }
  };
}
