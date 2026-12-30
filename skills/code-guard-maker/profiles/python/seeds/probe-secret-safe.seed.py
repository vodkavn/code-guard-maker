import hmac


def probe_secret_safe_seed(a: bytes, b: bytes) -> bool:
    return hmac.compare_digest(a, b)
