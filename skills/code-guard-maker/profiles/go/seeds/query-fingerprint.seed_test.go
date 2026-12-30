package queryfingerprint

import "testing"

// Detection fixture (PROFILE.md section 12): copy into the helper package
// and run the package tests; this test passes when the scan reports the
// repeated fingerprint (the production-shaped assertion lives in the
// target's db-tier tests, per PROFILE.md section 11).
func TestSeedFingerprintRecords(t *testing.T) {
	t.Parallel()
	records := []Record{
		{SQL: "SELECT * FROM legs WHERE chair_id = 1", Caller: "app/view.go:9"},
		{SQL: "SELECT * FROM legs WHERE chair_id = 2", Caller: "app/view.go:9"},
		{SQL: "SELECT * FROM legs WHERE chair_id = 3", Caller: "app/view.go:9"},
		{SQL: "SELECT * FROM legs WHERE chair_id = 4", Caller: "app/other.go:9"},
	}
	findings := Evaluate(GroupByFingerprint(records, 2), nil, nil)
	if len(findings) != 1 || findings[0].Count != 3 {
		t.Fatalf("findings = %+v, want one count-3 finding", findings)
	}
}
