def duplication_seed_a(values: list[int]) -> int:
    total = 0
    for value in values:
        if value > 0:
            total += value * 2
        elif value < 0:
            total -= value * 2
        else:
            total += 1
    return total
