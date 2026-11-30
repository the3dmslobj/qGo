// Pure helpers shared by the forms. Tested in format.test.ts.

/** 4500 → "฿45", 4550 → "฿45.50". */
export function formatBaht(cents: number): string {
  const baht = cents / 100;
  return `฿${Number.isInteger(baht) ? baht : baht.toFixed(2)}`;
}

/**
 * Reads a price typed in baht ("45", "45.5", "฿45.50", "1,200") and returns
 * satang, or null if it isn't a valid price (0 to 10,000 baht, 2 decimals).
 */
export function parseBaht(input: string): number | null {
  const cleaned = input.replace(/[฿,\s]/g, "");
  if (!/^\d+(\.\d{1,2})?$/.test(cleaned)) return null;
  const cents = Math.round(Number(cleaned) * 100);
  return cents >= 0 && cents <= 1_000_000 ? cents : null;
}

/** "10:30:00" (Postgres time) → "10:30" (time input). */
export function toTimeInput(value: string): string {
  return value.slice(0, 5);
}

/** Minutes since midnight for "HH:MM". */
export function minutesOf(time: string): number {
  const [h, m] = time.split(":").map(Number);
  return h * 60 + m;
}

/** Number of 10-minute pickup slots a stall open from–until gets per day. */
export function slotsPerDay(openFrom: string, openUntil: string): number {
  const span = minutesOf(openUntil) - minutesOf(openFrom);
  return span >= 10 ? Math.floor((span - 10) / 10) + 1 : 0;
}

export const INVITE_CODE_LENGTH = 10;
const INVITE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

/** Upper-cases and drops spaces and dashes, like the database does. */
export function normalizeInviteCode(input: string): string {
  return input.replace(/[\s-]/g, "").toUpperCase();
}

/** Why `input` can't be an invite code, or null if it can. */
export function inviteCodeProblem(input: string): string | null {
  const code = normalizeInviteCode(input);
  if (!code) return "Type a code, or use a random one.";
  const bad = [...new Set([...code].filter((c) => !INVITE_ALPHABET.includes(c)))];
  if (bad.length) {
    return `Not allowed: ${bad.join(" ")}. Use letters and 2–9; I, O, 0 and 1 are left out because they look alike.`;
  }
  if (code.length !== INVITE_CODE_LENGTH) {
    return `Codes are exactly ${INVITE_CODE_LENGTH} characters (this one has ${code.length}).`;
  }
  return null;
}

/** The first letter A–Z not used by another stall, for a new stall's prefix. */
export function nextFreeLetter(used: string[]): string {
  const taken = new Set(used.map((l) => l.toUpperCase()));
  for (let i = 0; i < 26; i++) {
    const letter = String.fromCharCode(65 + i);
    if (!taken.has(letter)) return letter;
  }
  return "Z";
}
