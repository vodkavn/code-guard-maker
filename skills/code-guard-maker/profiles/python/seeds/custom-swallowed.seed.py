def custom_swallowed_seed(load) -> None:
    try:
        load()
    except Exception:
        pass
