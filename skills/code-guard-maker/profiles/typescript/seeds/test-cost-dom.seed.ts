// @vitest-environment jsdom
import { describe, expect, it } from "vitest";

describe("pure arithmetic (seed)", () => {
  it("adds two numbers", () => {
    expect(1 + 1).toBe(2);
  });
});
