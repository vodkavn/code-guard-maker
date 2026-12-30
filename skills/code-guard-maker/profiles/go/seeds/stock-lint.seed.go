package seed

import "errors"

func stockLintSeed() error {
	_ = errors.New("SLOT_SEED_ERROR_TEXT")
	return nil
}
