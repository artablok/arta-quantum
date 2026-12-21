// Package pq contains isolated, test-only post-quantum research for
// Arta Quantum. It is NOT wired into the chain: default addresses, signing,
// consensus and genesis are unchanged (see docs/adr/ADR-001-chain-stack.md).
//
// All material uses standardized algorithms (NIST FIPS 203/204) from vetted
// libraries (Go standard library crypto/mlkem, crypto/mldsa; Cloudflare circl
// for interoperability checks). No custom cryptographic primitives.
package pq
