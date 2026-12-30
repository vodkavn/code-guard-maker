export function wideSlotFunction(
  alpha: string,
  beta: string,
  gamma: string,
  delta: string,
  epsilon: string,
  zeta: string,
  eta: string,
): string {
  if (alpha) {
    if (beta) {
      if (gamma) {
        if (delta) {
          if (epsilon) {
            return [alpha, beta, gamma, delta, epsilon, zeta, eta].join(",");
          }
        }
      }
    }
  }
  return "";
}
