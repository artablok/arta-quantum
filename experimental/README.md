# Post-quantum research (isolated, test-only)

**Status:** research deliverable for Milestone 3 — not integrated into Arta Quantum.
Nothing in this directory changes default addresses, signing, consensus or genesis.

## Rules

- Standardized algorithms only: NIST FIPS 203 (ML-KEM), FIPS 204 (ML-DSA), FIPS 205 (SLH-DSA awareness).
- Vetted libraries only: Go standard library (`crypto/mlkem`, `crypto/mldsa`) and Cloudflare `circl` for interoperability checks. No custom primitives.
- No "quantum-proof" claims. Measurements are reproduced by running the benchmarks yourself.

## Layout

- `pq/roundtrip_test.go` — fixed-seed ML-DSA round-trip tests and size checks (FIPS 204 layout); not external KAT vectors, conformance not claimed.
- `pq/bench_test.go` — keygen/sign/verify benchmarks: classical baselines (Ed25519, ECDSA-P256) vs ML-DSA-44/65/87.
- `pq/mlkem_test.go` — ML-KEM key-establishment round-trip and why KEM never replaces transaction signatures.
- `pq/interop_test.go` — cross-implementation interoperability checks (stdlib ⇄ circl).

## How to run

```bash
go test -v ./experimental/pq/...          # vectors + KEM tests
go test -bench=. -benchtime=100x -run=^$ ./experimental/pq/...   # quick benchmarks
go test -bench=. -benchtime=1s -run=^$ ./experimental/pq/...     # full run (manual)
```

CI runs these only via manual `workflow_dispatch` (`.github/workflows/pq-benchmarks.yml`).

## Measured results

_Measured on the maintainer workstation (WSL2, Ubuntu 24.04, go1.27.5, linux/amd64,
12 logical threads) on 2026-12-21 with `-benchtime=1s`. Single-core mobile figures
will be several times slower; ratios are the portable part.
Reproduce with the commands above — do not quote these numbers without re-running._

| Operation | Ed25519 | ECDSA-P256 | ML-DSA-44 | ML-DSA-65 | ML-DSA-87 |
|-----------|---------|-----------|-----------|-----------|-----------|
| KeyGen | 33,874 ns | 23,415 ns | 216,841 ns | 334,419 ns | 460,011 ns |
| Sign (256 B msg) | 25,098 ns | 34,027 ns | 463,285 ns | 760,889 ns | 833,571 ns |
| Verify | 59,216 ns | 73,232 ns | 130,069 ns | 207,363 ns | 326,030 ns |

Sizes (FIPS 204, fixed by the standard — not benchmarked):

| Artifact | Ed25519 | ECDSA-P256 | ML-DSA-65 |
|----------|---------|-----------|-----------|
| Public key | 32 B | 33 B (compressed) | 1,952 B |
| Signature | 64 B | ~70 B (ASN.1) | 3,309 B |

## Implications (validated against the measurements above)

1. **User transactions with ML-DSA-65 are computationally cheap enough for
   mobile**: ~0.76 ms to sign and ~0.21 ms to verify per transaction on a
   desktop core — a phone is slower, but these are one-per-user-action costs.
   The dominant cost is **size**: ~3.3 KB per signature vs 64 B for ed25519,
   which affects every broadcast, mempool entry, block and RPC response. Gas
   must price verification (`SigVerifyCostMlDsa65` exists for this in the SDK).
2. **Validator consensus signing should stay classical initially.** Verification
   is only ~3.5× slower, but vote signatures are ~52× larger (3,309 B vs 64 B);
   with 2/3+ validators signing per block, block gossip and state growth would
   multiply accordingly. Migration planning belongs in a dedicated ADR.
3. **ML-KEM is for encryption/key establishment** (e.g. wallet↔dApp session
   encryption, future confidential messaging) and cannot authenticate
   transactions (decapsulation is not a signature — see `mlkem_test.go`).
4. **Strategy comparison** (detailed in `docs/research/pq-strategies.md`):
   - *Classical launch + planned migration*: lowest risk at launch; requires the
     account re-keying flow to be designed and rehearsed before any PQ emergency.
   - *Hybrid signatures*: ~3.4 KB extra per user tx and roughly additive
     verification cost; standards/tooling still maturing.
   - *Native PQ signatures from genesis*: cleanest long-term; heaviest mobile/chain
     cost today and premature until PQ account keys are reviewed and enabled.
