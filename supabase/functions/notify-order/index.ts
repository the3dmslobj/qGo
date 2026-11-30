// notify-order: Supabase Database Webhook (public.orders, INSERT + UPDATE)
// → push notifications through Firebase Cloud Messaging HTTP v1.
//
// Deploy with --no-verify-jwt; requests are authenticated by the
// x-webhook-secret header instead. Secrets: WEBHOOK_SECRET,
// FCM_SERVICE_ACCOUNT. SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are
// provided by the platform (service role bypasses RLS: server-side only).

import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import { createFcmClient, type FcmClient, parseServiceAccount } from "./fcm.ts";
import { createHandler } from "./handler.ts";

// Created on first use, so a missing env var becomes a logged 500 instead of
// a crash at boot.
let db: SupabaseClient | null = null;
function supabase(): SupabaseClient {
  db ??= createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
  return db;
}

// Module scope, so the access token is reused while the isolate stays warm.
let fcm: FcmClient | null = null;
function getFcm(): FcmClient {
  fcm ??= createFcmClient({
    serviceAccount: parseServiceAccount(Deno.env.get("FCM_SERVICE_ACCOUNT")),
  });
  return fcm;
}

const handler = createHandler({
  webhookSecret: Deno.env.get("WEBHOOK_SECRET"),

  async getStallName(stallId) {
    const { data, error } = await supabase()
      .from("stalls")
      .select("name")
      .eq("id", stallId)
      .maybeSingle();
    if (error) {
      // Not fatal: the message falls back to "the stall".
      console.error("notify-order: stall lookup failed:", error.message);
      return null;
    }
    return (data?.name as string | undefined) ?? null;
  },

  async getStudentTokens(userId) {
    const { data, error } = await supabase()
      .from("profiles")
      .select("fcm_token")
      .eq("id", userId)
      .maybeSingle();
    if (error) throw new Error(`student token lookup: ${error.message}`);
    const token = data?.fcm_token as string | null | undefined;
    return token ? [token] : [];
  },

  async getStaffTokens(stallId) {
    const { data, error } = await supabase()
      .from("profiles")
      .select("fcm_token")
      .eq("role", "staff")
      .eq("stall_id", stallId)
      .not("fcm_token", "is", null);
    if (error) throw new Error(`staff token lookup: ${error.message}`);
    return (data ?? [])
      .map((row) => row.fcm_token as string | null)
      .filter((t): t is string => !!t);
  },

  async clearToken(token) {
    const { error } = await supabase()
      .from("profiles")
      .update({ fcm_token: null })
      .eq("fcm_token", token);
    if (error) throw new Error(error.message);
  },

  sendToToken(token, push) {
    return getFcm().sendToToken(token, push);
  },
});

Deno.serve(handler);
