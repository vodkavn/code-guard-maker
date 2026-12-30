import { describe, expect, it } from "vitest";

describe("tautology (seed)", () => {
  it("compares literals with themselves", () => {
    expect(1).toBe(1);
  });

  it("compares a value with itself", () => {
    const value = 42;
    expect(value).toBe(value);
  });
});
