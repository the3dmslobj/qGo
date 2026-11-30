// Firebase Cloud Messaging HTTP v1: OAuth2 access tokens from a service
// account (RS256 JWT signed with WebCrypto) and sending one message per
// device token. `fetch` and the clock are injectable for tests.

import type { Push } from "./messages.ts";

export const TOKEN_URL = "https://oauth2.googleapis.com/token";
export const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
export const JWT_BEARER_GRANT = "urn:ietf:params:oauth:grant-type:jwt-bearer";
export const ANDROID_CHANNEL_ID = "orders";

/** Refresh the access token this long before Google says it expires. */
const EXPIRY_MARGIN_MS = 5 * 60 * 1000;

export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

export interface SendResult {
  ok: boolean;
  /** FCM says the token is dead: remove it from the profile. */
  unregistered: boolean;
  status?: number;
  /** Short error summary, safe to log (never contains the token). */
  error?: string;
}

export type FetchFn = (
  input: string | URL | Request,
  init?: RequestInit,
) => Promise<Response>;

export interface FcmClientOptions {
  serviceAccount: ServiceAccount;
  fetch?: FetchFn;
  /** Milliseconds since the epoch. */
  now?: () => number;
}

export interface FcmClient {
  getAccessToken(): Promise<string>;
  sendToToken(token: string, push: Push): Promise<SendResult>;
}

/** Shortens a device token for logs. */
export function redactToken(token: string): string {
  return token.length <= 8 ? "***" : `${token.slice(0, 6)}…(${token.length})`;
}

/**
 * Parses the FCM_SERVICE_ACCOUNT secret. Errors never include the secret's
 * contents.
 */
export function parseServiceAccount(raw: string | undefined): ServiceAccount {
  if (!raw || !raw.trim()) {
    throw new Error("FCM_SERVICE_ACCOUNT is not set");
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(raw);
  } catch {
    throw new Error("FCM_SERVICE_ACCOUNT is not valid JSON");
  }
  const sa = parsed as Partial<Record<keyof ServiceAccount, unknown>>;
  for (const key of ["project_id", "client_email", "private_key"] as const) {
    if (typeof sa?.[key] !== "string" || !(sa[key] as string)) {
      throw new Error(`FCM_SERVICE_ACCOUNT is missing ${key}`);
    }
  }
  return {
    project_id: sa.project_id as string,
    client_email: sa.client_email as string,
    // Secrets pasted through some shells keep "\n" as two characters.
    private_key: (sa.private_key as string).replace(/\\n/g, "\n"),
  };
}

export function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === "string"
    ? new TextEncoder().encode(input)
    : input;
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(
    /=+$/,
    "",
  );
}

/** Decodes the base64 body of a "-----BEGIN PRIVATE KEY-----" PEM. */
export function pemToDer(pem: string): Uint8Array<ArrayBuffer> {
  const b64 = pem
    .replace(/-----BEGIN [^-]+-----/, "")
    .replace(/-----END [^-]+-----/, "")
    .replace(/\s+/g, "");
  const binary = atob(b64);
  const der = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) der[i] = binary.charCodeAt(i);
  return der;
}

export function importPrivateKey(pem: string): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    "pkcs8",
    pemToDer(pem),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
}

/** Builds the signed JWT assertion exchanged for an access token. */
export async function createSignedJwt(
  sa: ServiceAccount,
  key: CryptoKey,
  nowSeconds: number,
): Promise<string> {
  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: sa.client_email,
    scope: FCM_SCOPE,
    aud: TOKEN_URL,
    iat: nowSeconds,
    exp: nowSeconds + 3600,
  };
  const unsigned = `${base64UrlEncode(JSON.stringify(header))}.${
    base64UrlEncode(JSON.stringify(claims))
  }`;
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(unsigned),
  );
  return `${unsigned}.${base64UrlEncode(new Uint8Array(signature))}`;
}

export function fcmSendUrl(projectId: string): string {
  return `https://fcm.googleapis.com/v1/projects/${
    encodeURIComponent(projectId)
  }/messages:send`;
}

/** The HTTP v1 request body for one device token. */
export function buildFcmMessage(token: string, push: Push) {
  const data: Record<string, string> = {};
  for (const [key, value] of Object.entries(push.data)) {
    data[key] = String(value);
  }
  return {
    message: {
      token,
      notification: { title: push.title, body: push.body },
      data,
      android: {
        priority: "high",
        notification: { channel_id: ANDROID_CHANNEL_ID, sound: "default" },
      },
      apns: {
        payload: { aps: { sound: "default" } },
      },
    },
  };
}

interface FcmErrorBody {
  error?: {
    code?: number;
    message?: string;
    status?: string;
    details?: Array<{
      "@type"?: string;
      errorCode?: string;
      fieldViolations?: Array<{ field?: string; description?: string }>;
    }>;
  };
}

function fcmErrorCode(body: FcmErrorBody | null): string | undefined {
  return body?.error?.details?.find((d) =>
    d["@type"]?.endsWith("google.firebase.fcm.v1.FcmError")
  )?.errorCode;
}

/**
 * True when FCM rejected the device token itself (as opposed to the
 * payload, the project or our credentials), so it should be cleared.
 *
 * A 404 counts only with errorCode UNREGISTERED: a plain NOT_FOUND could
 * also mean a wrong project id, and must not wipe every token.
 */
export function isTokenRejected(
  status: number,
  body: FcmErrorBody | null,
): boolean {
  const code = fcmErrorCode(body);
  if (status === 404) return code === "UNREGISTERED";
  if (status === 400) {
    const err = body?.error;
    const invalidArgument = code === "INVALID_ARGUMENT" ||
      err?.status === "INVALID_ARGUMENT";
    if (!invalidArgument) return false;
    const aboutToken = (err?.details ?? []).some((d) =>
      (d.fieldViolations ?? []).some((v) =>
        v.field === "message.token"
      )
    ) || /registration token/i.test(err?.message ?? "");
    return aboutToken;
  }
  return false;
}

function summarizeError(status: number, body: FcmErrorBody | null): string {
  const code = fcmErrorCode(body) ?? body?.error?.status ?? "unknown";
  const message = (body?.error?.message ?? "").slice(0, 160);
  return `${status} ${code}${message ? `: ${message}` : ""}`;
}

export function createFcmClient(options: FcmClientOptions): FcmClient {
  const sa = options.serviceAccount;
  const doFetch: FetchFn = options.fetch ??
    ((input, init) => fetch(input, init));
  const now = options.now ?? (() => Date.now());

  let keyPromise: Promise<CryptoKey> | null = null;
  let cached: { token: string; expiresAt: number } | null = null;
  let inflight: Promise<string> | null = null;

  async function requestAccessToken(): Promise<string> {
    keyPromise ??= importPrivateKey(sa.private_key);
    let key: CryptoKey;
    try {
      key = await keyPromise;
    } catch (e) {
      keyPromise = null;
      throw new Error(
        `FCM private key could not be imported: ${(e as Error).name}`,
      );
    }
    const issuedAt = now();
    const assertion = await createSignedJwt(
      sa,
      key,
      Math.floor(issuedAt / 1000),
    );
    const res = await doFetch(TOKEN_URL, {
      method: "POST",
      headers: { "content-type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({ grant_type: JWT_BEARER_GRANT, assertion })
        .toString(),
    });
    const json = await res.json().catch(() => null) as
      | {
        access_token?: string;
        expires_in?: number;
        error?: string;
        error_description?: string;
      }
      | null;
    if (!res.ok || !json?.access_token) {
      const why = json?.error_description ?? json?.error ?? "no access_token";
      throw new Error(`OAuth token request failed (${res.status}): ${why}`);
    }
    const lifetimeMs = (Number(json.expires_in) || 3600) * 1000;
    cached = {
      token: json.access_token,
      expiresAt: issuedAt + lifetimeMs - EXPIRY_MARGIN_MS,
    };
    return json.access_token;
  }

  function getAccessToken(): Promise<string> {
    if (cached && now() < cached.expiresAt) {
      return Promise.resolve(cached.token);
    }
    // Concurrent sends share one token request.
    inflight ??= requestAccessToken().finally(() => {
      inflight = null;
    });
    return inflight;
  }

  async function post(token: string, push: Push): Promise<Response> {
    const accessToken = await getAccessToken();
    return doFetch(fcmSendUrl(sa.project_id), {
      method: "POST",
      headers: {
        authorization: `Bearer ${accessToken}`,
        "content-type": "application/json",
      },
      body: JSON.stringify(buildFcmMessage(token, push)),
    });
  }

  async function sendToToken(token: string, push: Push): Promise<SendResult> {
    let res = await post(token, push);
    if (res.status === 401) {
      // The cached access token was revoked or expired early: retry once.
      await res.body?.cancel();
      cached = null;
      res = await post(token, push);
    }
    if (res.ok) {
      await res.body?.cancel();
      return { ok: true, unregistered: false, status: res.status };
    }
    const body = await res.json().catch(() => null) as FcmErrorBody | null;
    return {
      ok: false,
      unregistered: isTokenRejected(res.status, body),
      status: res.status,
      error: summarizeError(res.status, body),
    };
  }

  return { getAccessToken, sendToToken };
}
