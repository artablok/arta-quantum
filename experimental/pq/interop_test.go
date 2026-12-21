package pq

import (
	"crypto/rand"
	"testing"

	"crypto/mldsa"

	circlmldsa65 "github.com/cloudflare/circl/sign/mldsa/mldsa65"
)

// TestInteropStdlibCircl checks that ML-DSA-65 keys and signatures are
// interchangeable between the Go standard library (crypto/mldsa) and
// Cloudflare circl — the property future wallet and chain integrations rely on.
func TestInteropStdlibCircl(t *testing.T) {
	seed := make([]byte, 32)
	if _, err := rand.Read(seed); err != nil {
		t.Fatal(err)
	}
	msg := []byte("arta quantum interop vector")

	// 1. Same seed -> identical public keys in both implementations.
	stdPriv, err := mldsa.NewPrivateKey(mldsa.MLDSA65(), seed)
	if err != nil {
		t.Fatal(err)
	}
	circlPub, _ := circlmldsa65.NewKeyFromSeed((*[32]byte)(seed))
	if got, want := stdPriv.PublicKey().Bytes(), circlPub.Bytes(); len(got) != len(want) || string(got) != string(want) {
		t.Fatalf("public keys differ: stdlib %d bytes, circl %d bytes", len(got), len(want))
	}

	// 2. stdlib signature verifies under circl.
	stdSig, err := stdPriv.Sign(nil, msg, &mldsa.Options{})
	if err != nil {
		t.Fatal(err)
	}
	if !circlmldsa65.Verify(circlPub, msg, nil, stdSig) {
		t.Fatal("circl rejected stdlib ML-DSA-65 signature")
	}

	// 3. circl signature verifies under stdlib.
	_, circlPriv := circlmldsa65.NewKeyFromSeed((*[32]byte)(seed))
	circlSig := make([]byte, 3309)
	if err := circlmldsa65.SignTo(circlPriv, msg, nil, false, circlSig); err != nil {
		t.Fatal(err)
	}
	if err := mldsa.Verify(stdPriv.PublicKey(), msg, circlSig, &mldsa.Options{}); err != nil {
		t.Fatalf("stdlib rejected circl ML-DSA-65 signature: %v", err)
	}
}
