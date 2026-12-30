package seed

import "crypto/subtle"

func probeSecretSafeSeed(a []byte, b []byte) bool {
	return subtle.ConstantTimeCompare(a, b) == 1
}
