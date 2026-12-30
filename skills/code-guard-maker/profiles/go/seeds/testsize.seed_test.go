package probe

import "testing"

func TestSeedOversized(t *testing.T) {
	value := 1
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
	assertEqual(t, value, 1)
}
