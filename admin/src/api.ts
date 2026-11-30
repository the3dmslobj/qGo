import { supabase } from "./supabase";

export interface AdminStall {
  id: string;
  name: string;
  description: string | null;
  open_from: string;
  open_until: string;
  paused: boolean;
  prep_minutes: number;
  slot_capacity: number;
  order_prefix: string;
  sort_order: number;
  menu_count: number;
  staff_count: number;
  active_invites: number;
  order_count: number;
}

export interface StallInput {
  name: string;
  description: string;
  openFrom: string;
  openUntil: string;
  prepMinutes: number;
  slotCapacity: number;
  orderPrefix: string;
  paused: boolean;
}

export interface MenuItem {
  id: string;
  stall_id: string;
  name: string;
  description: string | null;
  price_cents: number;
  category: string;
  available: boolean;
  sort_order: number;
}

export interface MenuItemInput {
  name: string;
  description: string;
  priceCents: number;
  category: string;
  available: boolean;
}

export interface Invite {
  code: string;
  created_at: string;
}

export interface StaffMember {
  user_id: string;
  display_name: string | null;
  email: string;
}

/** A database error with its stable code (e.g. `prefix_taken`). */
export class ApiError extends Error {
  constructor(
    readonly code: string,
    readonly detail?: string,
  ) {
    super(code);
  }
}

async function rpc<T>(fn: string, params?: Record<string, unknown>): Promise<T> {
  const { data, error } = await supabase.rpc(fn, params);
  if (error) throw new ApiError(error.message, error.details ?? undefined);
  return data as T;
}

export const api = {
  isAdmin: () => rpc<boolean>("is_admin"),

  stalls: () => rpc<AdminStall[]>("admin_stalls"),

  /** Creates (id null) or updates a stall. A new stall returns its first code. */
  async saveStall(id: string | null, s: StallInput) {
    const rows = await rpc<{ stall_id: string; invite_code: string | null }[]>(
      "admin_save_stall",
      {
        p_id: id,
        p_name: s.name,
        p_description: s.description,
        p_open_from: s.openFrom,
        p_open_until: s.openUntil,
        p_prep_minutes: s.prepMinutes,
        p_slot_capacity: s.slotCapacity,
        p_order_prefix: s.orderPrefix,
        p_paused: s.paused,
      },
    );
    return { stallId: rows[0].stall_id, inviteCode: rows[0].invite_code };
  },

  deleteStall: (id: string) => rpc<void>("admin_delete_stall", { p_id: id }),

  async menu(stallId: string): Promise<MenuItem[]> {
    const { data, error } = await supabase
      .from("menu_items")
      .select("id, stall_id, name, description, price_cents, category, available, sort_order")
      .eq("stall_id", stallId)
      .order("category")
      .order("sort_order");
    if (error) throw new ApiError(error.message);
    return data as MenuItem[];
  },

  saveMenuItem: (id: string | null, stallId: string, m: MenuItemInput) =>
    rpc<string>("admin_save_menu_item", {
      p_id: id,
      p_stall_id: stallId,
      p_name: m.name,
      p_description: m.description,
      p_price_cents: m.priceCents,
      p_category: m.category,
      p_available: m.available,
    }),

  deleteMenuItem: (id: string) => rpc<void>("admin_delete_menu_item", { p_id: id }),

  invites: (stallId: string) => rpc<Invite[]>("admin_list_invites", { p_stall_id: stallId }),

  createInvite: (stallId: string, code?: string) =>
    rpc<string>("admin_create_invite", { p_stall_id: stallId, p_code: code ?? null }),

  revokeInvite: (code: string) => rpc<void>("admin_revoke_invite", { p_code: code }),

  staff: (stallId: string) => rpc<StaffMember[]>("admin_stall_staff", { p_stall_id: stallId }),

  removeStaff: (userId: string) => rpc<void>("admin_remove_staff", { p_user_id: userId }),
};

const MESSAGES: Record<string, string> = {
  not_admin: "This account isn't an admin.",
  not_authenticated: "Your session ended. Sign in again.",
  invalid_name: "Give it a name (up to 60 characters).",
  name_taken: "Another stall already has that name.",
  description_too_long: "Keep the description under 200 characters.",
  invalid_hours: "Closing time must be at least 10 minutes after opening time.",
  invalid_prep: "Prep time is 0 to 120 minutes.",
  invalid_capacity: "Orders per slot is 1 to 100.",
  invalid_prefix: "The order letter is one letter, A to Z.",
  stall_not_found: "That stall no longer exists. Refresh the page.",
  stall_has_orders:
    "This stall has orders, so it can't be deleted (they're kept for history). Pause it instead.",
  invalid_price: "Prices are 0 to ฿10,000.",
  invalid_category: "Keep the category under 30 characters.",
  item_not_found: "That dish no longer exists. Refresh the page.",
  invalid_invite_format: "Codes are 10 letters and digits 2–9, without I, O, 0 or 1.",
  invite_taken: "That code is already used. Try another one.",
  too_many_invites: "This stall has 20 active codes. Turn one off first.",
  invite_not_found: "That code was already turned off.",
  staff_not_found: "That person is no longer staff here.",
};

/** A sentence for any error from the API. */
export function errorMessage(error: unknown): string {
  if (error instanceof ApiError) {
    if (error.code === "prefix_taken") {
      return `Another stall already uses the letter ${error.detail ?? ""}. Pick a different one.`;
    }
    return MESSAGES[error.code] ?? error.code;
  }
  if (error instanceof Error) {
    return /fetch|network/i.test(error.message)
      ? "Can't reach the server. Check your connection and try again."
      : error.message;
  }
  return "Something went wrong. Try again.";
}
