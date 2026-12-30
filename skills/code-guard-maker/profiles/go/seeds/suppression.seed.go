package seed

import "errors"

//nolint:errcheck // SLOT_SEED_SUPPRESSION_REASON
func suppressionSeed() error {
	_ = errors.New("SLOT_SEED_ERROR_TEXT")
	return nil
}
