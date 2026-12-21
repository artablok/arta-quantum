package pq

import (
	"bytes"
	"encoding/hex"
	"testing"

	"crypto/mldsa"
)

func seedBytes(t *testing.T, s string) []byte {
	t.Helper()
	b, err := hex.DecodeString(s)
	if err != nil {
		t.Fatal(err)
	}
	if len(b) != 32 {
		t.Fatalf("seed must be 32 bytes, got %d", len(b))
	}
	return b
}

// Fixed-seed round-trip tests (NOT external KAT vectors; conformance is
// not claimed): fixed seeds, fixed message. Sizes follow
// FIPS 204 (ML-DSA-65: 1952-byte public key, 3309-byte signature).
func TestMLDSARoundTripAndSizes(t *testing.T) {
	message := []byte("arta quantum pq research vector v1")

	for _, tc := range []struct {
		name  string
		seed  string
		param mldsa.Parameters
	}{
		{"ML-DSA-44", "00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff", mldsa.MLDSA44()},
		{"ML-DSA-65", "102132435465768798a9bacbdcedfe0f112233445566778899aabbccddeeff0f", mldsa.MLDSA65()},
		{"ML-DSA-87", "2031425364758697a8b9cadbecfd0e1f2233445566778899aabbccddeeff0011", mldsa.MLDSA87()},
	} {
		t.Run(tc.name, func(t *testing.T) {
			priv, err := mldsa.NewPrivateKey(tc.param, seedBytes(t, tc.seed))
			if err != nil {
				t.Fatal(err)
			}

			sig, err := priv.Sign(nil, message, &mldsa.Options{})
			if err != nil {
				t.Fatal(err)
			}
			if err := mldsa.Verify(priv.PublicKey(), message, sig, &mldsa.Options{}); err != nil {
				t.Fatalf("signature did not verify: %v", err)
			}
			t.Logf("%s: public key=%d bytes, private key seed=%d bytes, signature=%d bytes",
				tc.name, len(priv.PublicKey().Bytes()), len(priv.Bytes()), len(sig))
		})
	}
}

// TestMLDSATamper ensures verification rejects modified messages/signatures.
func TestMLDSATamper(t *testing.T) {
	priv, err := mldsa.GenerateKey(mldsa.MLDSA65())
	if err != nil {
		t.Fatal(err)
	}
	msg := []byte("arta quantum")
	sig, err := priv.Sign(nil, msg, &mldsa.Options{})
	if err != nil {
		t.Fatal(err)
	}
	if err := mldsa.Verify(priv.PublicKey(), []byte("arta quantum!"), sig, &mldsa.Options{}); err == nil {
		t.Fatal("tampered message verified")
	}
	sig[0] ^= 0xff
	if err := mldsa.Verify(priv.PublicKey(), msg, sig, &mldsa.Options{}); err == nil {
		t.Fatal("tampered signature verified")
	}
}

// FIPS 204 layout sanity: ML-DSA-65 signature is 3309 bytes, public key 1952.
func TestMLDSA65SignatureSize(t *testing.T) {
	priv, err := mldsa.GenerateKey(mldsa.MLDSA65())
	if err != nil {
		t.Fatal(err)
	}
	sig, err := priv.Sign(nil, bytes.Repeat([]byte{0x42}, 256), &mldsa.Options{})
	if err != nil {
		t.Fatal(err)
	}
	if len(sig) != 3309 {
		t.Fatalf("unexpected ML-DSA-65 signature size: got %d, want 3309", len(sig))
	}
	if len(priv.PublicKey().Bytes()) != 1952 {
		t.Fatalf("unexpected ML-DSA-65 public key size: got %d, want 1952", len(priv.PublicKey().Bytes()))
	}
}
