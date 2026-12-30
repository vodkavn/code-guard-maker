declare const db: {
  order: { findUnique: (args: { where: { id: number } }) => Promise<unknown> };
};

export async function queryLoopSeed(orderIds: number[]): Promise<unknown[]> {
  const orders = [];
  for (const id of orderIds) {
    orders.push(await db.order.findUnique({ where: { id } }));
  }
  return orders;
}
