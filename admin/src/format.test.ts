import { describe, expect, it } from "vitest";
import {
  formatBaht,
  inviteCodeProblem,
  nextFreeLetter,
  normalizeInviteCode,
  parseBaht,
  slotsPerDay,
  toTimeInput,
} from "./format";

describe("money", () => {
  it("formats satang as baht", () => {
    expect(formatBaht(4500)).toBe("฿45");
    expect(formatBaht(4550)).toBe("฿45.50");
  });
  it("reads typed prices", () => {
    expect(parseBaht("45")).toBe(4500);
    expect(parseBaht("฿45.5")).toBe(4550);
    expect(parseBaht("1,200")).toBe(120000);
    expect(parseBaht("0")).toBe(0);
  });
  it("rejects bad prices", () => {
    for (const bad of ["", "abc", "-5", "4.555", "10000.01"]) expect(parseBaht(bad)).toBeNull();
  });
});

describe("hours", () => {
  it("trims seconds from Postgres times", () => {
    expect(toTimeInput("10:30:00")).toBe("10:30");
  });
  it("counts 10-minute slots, the last one 10 minutes before closing", () => {
    expect(slotsPerDay("11:00", "13:00")).toBe(12);
    expect(slotsPerDay("10:30", "14:30")).toBe(24);
    expect(slotsPerDay("11:00", "11:10")).toBe(1);
    expect(slotsPerDay("11:00", "11:05")).toBe(0);
    expect(slotsPerDay("14:00", "10:00")).toBe(0);
  });
});

describe("invite codes", () => {
  it("normalises like the database", () => {
    expect(normalizeInviteCode(" ndlb-ar 2468 ")).toBe("NDLBAR2468");
  });
  it("accepts valid codes", () => {
    expect(inviteCodeProblem("NDLBAR2468")).toBeNull();
  });
  it("names look-alike characters and wrong lengths", () => {
    expect(inviteCodeProblem("NOODLE2026")).toContain("Not allowed: O 0");
    expect(inviteCodeProblem("ABC234")).toContain("this one has 6");
  });
});

describe("order letters", () => {
  it("suggests the first free letter", () => {
    expect(nextFreeLetter(["A", "B", "D"])).toBe("C");
    expect(nextFreeLetter([])).toBe("A");
  });
});
