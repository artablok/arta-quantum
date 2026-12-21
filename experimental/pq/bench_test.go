package pq

import (
	"crypto/ecdsa"
	"crypto/ed25519"
	"crypto/elliptic"
	"crypto/rand"
	"testing"

	"crypto/mldsa"
)

// Benchmarks for the two signing scenarios in the research brief:
//   - user-transaction signing (ML-DSA-65 is the SDK's PQ account key type)
//   - validator signing (ed25519 today; ML-DSA for comparison)
//
// plus classical baselines for context.
func benchMessage(size int) []byte {
	m := make([]byte, size)
	for i := range m {
		m[i] = byte(i % 251)
	}
	return m
}

var benchMsg = benchMessage(256)

func BenchmarkKeyGen(b *testing.B) {
	b.Run("Ed25519", func(b *testing.B) {
		for i := 0; i < b.N; i++ {
			if _, _, err := ed25519.GenerateKey(rand.Reader); err != nil {
				b.Fatal(err)
			}
		}
	})
	b.Run("ECDSA-P256", func(b *testing.B) {
		for i := 0; i < b.N; i++ {
			if _, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader); err != nil {
				b.Fatal(err)
			}
		}
	})
	for _, n := range []struct {
		name   string
		params mldsa.Parameters
	}{
		{"ML-DSA-44", mldsa.MLDSA44()},
		{"ML-DSA-65", mldsa.MLDSA65()},
		{"ML-DSA-87", mldsa.MLDSA87()},
	} {
		b.Run(n.name, func(b *testing.B) {
			for i := 0; i < b.N; i++ {
				if _, err := mldsa.GenerateKey(n.params); err != nil {
					b.Fatal(err)
				}
			}
		})
	}
}

func BenchmarkSign(b *testing.B) {
	_, edPriv, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		b.Fatal(err)
	}
	ecPriv, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		b.Fatal(err)
	}
	type key struct {
		name string
		priv *mldsa.PrivateKey
	}
	keys := []key{}
	for _, n := range []struct {
		name   string
		params mldsa.Parameters
	}{
		{"ML-DSA-44", mldsa.MLDSA44()},
		{"ML-DSA-65", mldsa.MLDSA65()},
		{"ML-DSA-87", mldsa.MLDSA87()},
	} {
		k, err := mldsa.GenerateKey(n.params)
		if err != nil {
			b.Fatal(err)
		}
		keys = append(keys, key{n.name, k})
	}

	b.Run("Ed25519", func(b *testing.B) {
		for i := 0; i < b.N; i++ {
			ed25519.Sign(edPriv, benchMsg)
		}
	})
	b.Run("ECDSA-P256", func(b *testing.B) {
		hash := make([]byte, 32)
		for i := 0; i < b.N; i++ {
			if _, err := ecdsa.SignASN1(rand.Reader, ecPriv, hash); err != nil {
				b.Fatal(err)
			}
		}
	})
	for _, k := range keys {
		b.Run(k.name, func(b *testing.B) {
			for i := 0; i < b.N; i++ {
				if _, err := k.priv.Sign(nil, benchMsg, &mldsa.Options{}); err != nil {
					b.Fatal(err)
				}
			}
		})
	}
}

func BenchmarkVerify(b *testing.B) {
	edPub, edPriv, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		b.Fatal(err)
	}
	edSig := ed25519.Sign(edPriv, benchMsg)
	ecPriv, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		b.Fatal(err)
	}
	hash := make([]byte, 32)
	ecSig, err := ecdsa.SignASN1(rand.Reader, ecPriv, hash)
	if err != nil {
		b.Fatal(err)
	}

	type key struct {
		name string
		priv *mldsa.PrivateKey
		sig  []byte
	}
	keys := []key{}
	for _, n := range []struct {
		name   string
		params mldsa.Parameters
	}{
		{"ML-DSA-44", mldsa.MLDSA44()},
		{"ML-DSA-65", mldsa.MLDSA65()},
		{"ML-DSA-87", mldsa.MLDSA87()},
	} {
		k, err := mldsa.GenerateKey(n.params)
		if err != nil {
			b.Fatal(err)
		}
		sig, err := k.Sign(nil, benchMsg, &mldsa.Options{})
		if err != nil {
			b.Fatal(err)
		}
		keys = append(keys, key{n.name, k, sig})
	}

	b.Run("Ed25519", func(b *testing.B) {
		for i := 0; i < b.N; i++ {
			if !ed25519.Verify(edPub, benchMsg, edSig) {
				b.Fatal("bad signature")
			}
		}
	})
	b.Run("ECDSA-P256", func(b *testing.B) {
		for i := 0; i < b.N; i++ {
			if !ecdsa.VerifyASN1(&ecPriv.PublicKey, hash, ecSig) {
				b.Fatal("bad signature")
			}
		}
	})
	for _, k := range keys {
		b.Run(k.name, func(b *testing.B) {
			for i := 0; i < b.N; i++ {
				if err := mldsa.Verify(k.priv.PublicKey(), benchMsg, k.sig, &mldsa.Options{}); err != nil {
					b.Fatal("bad signature")
				}
			}
		})
	}
}
