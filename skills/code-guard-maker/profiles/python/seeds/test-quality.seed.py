import unittest


class TestQualitySeed(unittest.TestCase):
    def test_seed_without_assertion(self):
        slot_value = 1
        _ = slot_value
