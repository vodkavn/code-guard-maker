// oxlint-disable-next-line typescript/no-explicit-any
export function suppressedSlot(value: unknown): string {
  const slot = value as any;
  return String(slot);
}
