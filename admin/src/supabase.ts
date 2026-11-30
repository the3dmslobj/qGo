import { createClient, type SupabaseClient } from "@supabase/supabase-js";

const url = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY as string | undefined;

/** True when the build has the Supabase URL and publishable key. */
export const isConfigured = Boolean(url && key);

/**
 * The same project and public key as the mobile app. Everything an admin can
 * do goes through `admin_*` database functions that check the `admins` table,
 * so this key on its own grants nothing beyond what any signed-in user has.
 */
export const supabase: SupabaseClient = createClient(
  url ?? "https://example.invalid",
  key ?? "missing",
  { auth: { persistSession: true, autoRefreshToken: true } },
);
