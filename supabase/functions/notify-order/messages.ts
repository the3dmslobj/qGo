// Pure push-message logic for notify-order. No I/O and no Deno APIs, so it
// can be unit tested without network, env or a Supabase project.

export type OrderStatus =
  | "placed"
  | "accepted"
  | "preparing"
  | "ready"
  | "collected"
  | "cancelled"
  | "no_show";

/** The columns of public.orders this function reads. */
export interface OrderRecord {
  id: string;
  order_no: string;
  user_id: string;
  stall_id: string;
  slot_time: string;
  status: OrderStatus;
  delay_minutes?: number | null;
  customer_name?: string | null;
  cancel_reason?: string | null;
  [column: string]: unknown;
}

/** Body of a Supabase Database Webhook call. */
export interface WebhookPayload {
  type: "INSERT" | "UPDATE" | "DELETE";
  table: string;
  schema: string;
  record: OrderRecord | null;
  old_record: OrderRecord | null;
}

export type PushKind = "new_order" | "ready" | "delayed" | "cancelled";
export type Audience = "student" | "staff";

export interface PushData {
  order_id: string;
  order_no: string;
  kind: PushKind;
  route: string;
  [key: string]: string;
}

export interface Push {
  audience: Audience;
  title: string;
  body: string;
  data: PushData;
}

export type KindDecision = { kind: PushKind } | { skip: string };

/** Statuses in which the kitchen is still working on the order. */
const ACTIVE_STATUSES: ReadonlySet<string> = new Set([
  "placed",
  "accepted",
  "preparing",
]);

/**
 * cancel_order() (the student's own cancel button) writes exactly this
 * reason. The student already knows, so they get no push for it.
 */
export const STUDENT_CANCEL_REASON = "Cancelled by student";

/** Thailand has had no DST since 1920, so Bangkok is always UTC+7. */
const BANGKOK_OFFSET_MS = 7 * 60 * 60 * 1000;

/**
 * Formats an ISO timestamp as HH:mm wall-clock time in Asia/Bangkok.
 * Returns null when the value can't be parsed.
 */
export function formatBangkokTime(
  iso: string,
  addMinutes = 0,
): string | null {
  const ms = Date.parse(iso);
  if (Number.isNaN(ms)) return null;
  const local = new Date(ms + addMinutes * 60_000 + BANGKOK_OFFSET_MS);
  const hh = String(local.getUTCHours()).padStart(2, "0");
  const mm = String(local.getUTCMinutes()).padStart(2, "0");
  return `${hh}:${mm}`;
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isOrderRecord(value: unknown): value is OrderRecord {
  return isObject(value) &&
    typeof value.id === "string" &&
    typeof value.order_no === "string" &&
    typeof value.user_id === "string" &&
    typeof value.stall_id === "string" &&
    typeof value.slot_time === "string" &&
    typeof value.status === "string";
}

/**
 * Checks the shape of a webhook body. Returns null when it isn't a
 * Database Webhook payload at all (the caller answers 400).
 */
export function parseWebhookPayload(value: unknown): WebhookPayload | null {
  if (!isObject(value)) return null;
  const { type, table, schema, record, old_record } = value;
  if (type !== "INSERT" && type !== "UPDATE" && type !== "DELETE") return null;
  if (typeof table !== "string" || typeof schema !== "string") return null;
  return {
    type,
    table,
    schema,
    record: isOrderRecord(record) ? record : null,
    old_record: isOrderRecord(old_record) ? old_record : null,
  };
}

function delayOf(record: OrderRecord): number {
  const n = Number(record.delay_minutes ?? 0);
  return Number.isFinite(n) ? n : 0;
}

/**
 * Decides which push (if any) a webhook call should produce.
 *
 * When one UPDATE changes several things, a status change to 'ready' or
 * 'cancelled' wins over a delay: once the order is ready or cancelled, the
 * old ready time no longer matters. A delay is only announced while the
 * order is still active (placed, accepted or preparing).
 */
export function detectKind(payload: WebhookPayload): KindDecision {
  if (payload.schema !== "public" || payload.table !== "orders") {
    return { skip: "not_orders_table" };
  }
  if (payload.type === "DELETE") return { skip: "delete" };
  const record = payload.record;
  if (!record) return { skip: "missing_record" };

  if (payload.type === "INSERT") return { kind: "new_order" };

  const old = payload.old_record;
  if (!old) return { skip: "missing_old_record" };

  if (record.status !== old.status) {
    if (record.status === "ready") return { kind: "ready" };
    if (record.status === "cancelled") {
      if ((record.cancel_reason ?? "").trim() === STUDENT_CANCEL_REASON) {
        return { skip: "cancelled_by_student" };
      }
      return { kind: "cancelled" };
    }
  }

  if (delayOf(record) > delayOf(old)) {
    if (ACTIVE_STATUSES.has(record.status)) return { kind: "delayed" };
    return { skip: "delay_on_inactive_order" };
  }

  if (record.status !== old.status) return { skip: `status_${record.status}` };
  return { skip: "no_relevant_change" };
}

/** True when building this kind of push needs the stall's name. */
export function needsStallName(kind: PushKind): boolean {
  return kind === "ready" || kind === "cancelled";
}

export function studentRoute(orderId: string): string {
  return `/s/orders/${orderId}`;
}

export function staffRoute(orderId: string): string {
  return `/staff/board/orders/${orderId}`;
}

function orderLabel(orderNo: string): string {
  return orderNo.startsWith("#") ? orderNo : `#${orderNo}`;
}

function data(
  record: OrderRecord,
  kind: PushKind,
  audience: Audience,
): PushData {
  return {
    order_id: record.id,
    order_no: record.order_no,
    kind,
    route: audience === "staff"
      ? staffRoute(record.id)
      : studentRoute(record.id),
  };
}

/**
 * Builds the pushes for one webhook call. Returns [] when nothing should be
 * sent (see detectKind for the reason).
 */
export function buildPushes(
  payload: WebhookPayload,
  ctx: { stallName?: string | null } = {},
): Push[] {
  const decision = detectKind(payload);
  if ("skip" in decision) return [];
  const record = payload.record!;
  const label = orderLabel(record.order_no);
  const stall = ctx.stallName?.trim() || "the stall";

  switch (decision.kind) {
    case "new_order": {
      const name = record.customer_name?.trim() || "A student";
      const time = formatBangkokTime(record.slot_time);
      return [{
        audience: "staff",
        title: `New order ${label}`,
        body: time ? `Pickup ${time} · ${name}` : name,
        data: data(record, "new_order", "staff"),
      }];
    }
    case "ready":
      return [{
        audience: "student",
        title: "Your order is ready",
        body:
          `${label} is ready at ${stall}. Show your QR code at the counter.`,
        data: data(record, "ready", "student"),
      }];
    case "delayed": {
      const added = delayOf(record) - delayOf(payload.old_record!);
      const time = formatBangkokTime(record.slot_time, delayOf(record));
      return [{
        audience: "student",
        title: "Your order is delayed",
        body: time
          ? `${label} will be ready at ${time} (+${added} min).`
          : `${label} is running ${added} min late.`,
        data: data(record, "delayed", "student"),
      }];
    }
    case "cancelled": {
      const reason = record.cancel_reason?.trim();
      return [{
        audience: "student",
        title: "Your order was cancelled",
        body: reason
          ? `${label} at ${stall}: ${reason}`
          : `${label} at ${stall} was cancelled.`,
        data: data(record, "cancelled", "student"),
      }];
    }
  }
}
