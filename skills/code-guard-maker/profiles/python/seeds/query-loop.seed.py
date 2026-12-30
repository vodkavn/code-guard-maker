def query_loop_seed(session, order_ids: list[int]) -> list:
    rows = []
    for order_id in order_ids:
        rows.append(session.query(order_id))
    return rows
