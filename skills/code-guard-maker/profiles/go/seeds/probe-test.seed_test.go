package seed

import "testing"

func TestProbeWithAssertion(t *testing.T) {
	slotValue := 1
	if slotValue != 1 {
		t.Fatalf("SLOT_PROBE_MESSAGE: got %d", slotValue)
	}
}
