export async function loadSlot(): Promise<number> {
  return 1;
}

export function fireAndForgetSlot(): void {
  loadSlot();
}
