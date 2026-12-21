# PQ signature strategy comparison

**Owner:** Arta Blockchain LLC · research note for Milestone 3 · 2026-12-21
**Status:** research — no production decision is implied. No "quantum-proof" claims.

## Question

How should Arta Quantum handle transaction/validator signatures in a world where
NIST PQ standards (FIPS 203/204/205) are final and Cosmos SDK v0.55 exposes
ML-DSA account key support, but PQ tooling, hardware support and ecosystem
practice are still young?

## Options compared

### A. Classical launch + planned migration

Launch with battle-tested signatures (secp256k1 accounts, ed25519 consensus),
rehearse account re-keying, enable PQ accounts later via a coordinated upgrade.

- Pros: smallest attack surface at launch; every wallet/HSM/explorer integration
  works day one; migration path exists in the SDK and is exercised deliberately.
- Cons: requires discipline — re-keying must be tested *before* it is needed; a
  sudden cryptanalytic breakthrough would force a rushed, higher-risk migration.
- Cost today: none beyond designing and rehearsing the re-keying flow.

### B. Hybrid signatures (classical + PQ bound together)

Every transaction carries both a classical and an ML-DSA signature; chain
accepts iff both verify.

- Pros: security holds even if one primitive breaks; no flag-day migration.
- Cons: artifacts ~3.4 KB larger per signature and verification cost roughly
  additive; wallet UX must present two key ceremonies; hybrid formats/standards
  are still stabilizing; gas accounting more complex.
- Cost today: ~3.4 KB extra per user tx; ~2x signature verification cost.

### C. Native PQ signatures from genesis

Accounts are ML-DSA from day one (as SDK v0.55 allows), consensus stays ed25519.

- Pros: cleanest long-term posture; no debt; "PQ-native" identity for the chain.
- Cons: hardware wallet support is nascent; signature size (~3.3 KB) affects
  every RPC response, mempool and block; mobile verification cost must be
  measured (see `experimental/README.md`); emergency fallback to classical is
  politically/technically hard once funds sit behind PQ keys.
- Cost today: ~3.3 KB per user signature; verification priced via
  `SigVerifyCostMlDsa65`; ecosystem friction.

## Recommendation (research-level)

Adopt **Option A now**, keep **Option B** as the modeled fallback, and re-evaluate
**Option C** for a future testnet once: (1) wallet signing UX for 2 KB keys is
prototyped, (2) verification costs are measured on mobile-class hardware, and
(3) the SDK's ML-DSA path has more ecosystem mileage (track upstream releases and
the vendor support matrix). Record any change of direction as a new ADR.

## Why ML-KEM does not appear above

ML-KEM (FIPS 203) solves key establishment/encryption, not authentication. A KEM
"signature" would be forgeable by the encapsulation-key holder, so transaction
authentication must come from signature schemes (ML-DSA / SLH-DSA). ML-KEM remains
relevant for wallet↔dApp session encryption and future confidential transport —
tracked in `experimental/pq/mlkem_test.go`.
