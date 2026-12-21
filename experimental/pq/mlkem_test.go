package pq

import (
	"bytes"
	"testing"

	"crypto/mlkem"
)

// TestMLKEMRoundTrip demonstrates ML-KEM (FIPS 203) usage for encryption key
// establishment — the scenario it is standardized for. It is NOT a signature
// scheme and must never be used to authenticate transactions: the holder of an
// encapsulation key can decapsulate, so "signing" with KEM would be forgeable
// by design.
func TestMLKEMRoundTrip(t *testing.T) {
	t.Run("ML-KEM-768", func(t *testing.T) {
		dk, err := mlkem.GenerateKey768()
		if err != nil {
			t.Fatal(err)
		}
		ekBytes := dk.EncapsulationKey().Bytes()

		ek, err := mlkem.NewEncapsulationKey768(ekBytes) // peer side, public bytes only
		if err != nil {
			t.Fatal(err)
		}
		shared, ct := ek.Encapsulate()
		shared2, err := dk.Decapsulate(ct)
		if err != nil {
			t.Fatal(err)
		}
		if !bytes.Equal(shared, shared2) {
			t.Fatal("shared secrets differ")
		}
		t.Logf("ML-KEM-768: encapsulation key=%d bytes, ciphertext=%d bytes, shared secret=%d bytes",
			len(ekBytes), len(ct), len(shared))
	})

	t.Run("ML-KEM-1024", func(t *testing.T) {
		dk, err := mlkem.GenerateKey1024()
		if err != nil {
			t.Fatal(err)
		}
		ekBytes := dk.EncapsulationKey().Bytes()

		ek, err := mlkem.NewEncapsulationKey1024(ekBytes)
		if err != nil {
			t.Fatal(err)
		}
		shared, ct := ek.Encapsulate()
		shared2, err := dk.Decapsulate(ct)
		if err != nil {
			t.Fatal(err)
		}
		if !bytes.Equal(shared, shared2) {
			t.Fatal("shared secrets differ")
		}
		t.Logf("ML-KEM-1024: encapsulation key=%d bytes, ciphertext=%d bytes, shared secret=%d bytes",
			len(ekBytes), len(ct), len(shared))
	})
}

// TestMLKEMBadCiphertext ensures decapsulation never fails hard (implicit
// rejection) — a property callers must not rely on for authentication.
func TestMLKEMBadCiphertext(t *testing.T) {
	dk, err := mlkem.GenerateKey768()
	if err != nil {
		t.Fatal(err)
	}
	_, ct := dk.EncapsulationKey().Encapsulate()
	ct[0] ^= 0xff
	if _, err := dk.Decapsulate(ct); err != nil {
		t.Fatalf("decapsulation of corrupted ciphertext errored: %v", err)
	}
}
