# ADR-001: Chain technology stack for Arta Quantum

- **Status:** accepted (implementation in progress)
- **Date:** 2026-12-21
- **Author:** Arta Blockchain
- **Context:** Milestone 1 of the Arta Quantum build assignment

## Decision

Arta Quantum is built as a **new, independent Cosmos SDK application** using:

| Component | Pinned version | Role |
|-----------|----------------|------|
| Go toolchain | go1.27.5 (module requires go ≥ 1.26.11) | build |
| Cosmos SDK | v0.55.2 | application framework |
| CometBFT | v0.40.1 | consensus engine |
| cosmos-sdk store | v2.0.0 | storage layer |
| Binary name | `artad` | node/CLI |
| Devnet chain ID | `arta-quantum-devnet-1` | identity |
| Test base denom | `uarta`; display `ARTA` (decimals undecided) | denomination |

Dependency versions are pinned in `go.mod`/`go.sum` and will only move via a new ADR.

## Evidence (checked 2026-12-21)

1. **Cosmos SDK v0.55.2** is the latest SDK release (published 2026-12-05); its `go.mod`
   requires `go 1.26.11` and `github.com/cometbft/cometbft v0.40.0`.
2. **CometBFT v0.40.1** is the latest CometBFT release (published 2026-12-05).
   Cosmos Hub production (gaia v29.1.0) runs SDK v0.53.8 / CometBFT v0.38.25 with
   ibc-go v10.7.0 — evidence the v0.5x line is production-proven and the v0.40
   CometBFT line is the current target for new chains.
   [Cosmos Hub operator docs](https://docs.cosmos.network/hub/latest)
3. **Post-quantum readiness of the stack:** the SDK v0.55 / CometBFT v0.40 line is the
   first to carry post-quantum account-key support (ML-DSA-65 per FIPS 204):
   - [Post-Quantum Cryptography Vendor Support Matrix (2026)](https://www.postquantumfield.com/blog/pqc-vendor-support-matrix/) records Cosmos SDK v0.55.0 / CometBFT v0.40.0 with ML-DSA-65 account key types and explicit validator/consensus key enablement.
   - [Akash AEP-97](https://akash.network/roadmap/aep-97/) specifies ML-DSA-65 accounts
     (1,952-byte public key, 3,309-byte signature) on the v0.55/v0.40 route.
   - This makes the chosen stack uniquely aligned with our PQ-migration requirement
     among mature frameworks today.
4. **NIST standards:** FIPS 203 (ML-KEM), FIPS 204 (ML-DSA), FIPS 205 (SLH-DSA) are
   finalized; NIST urges starting integration now.
   [NIST, 2024-08](https://www.nist.gov/news-events/news/2024/08/nist-releases-first-3-finalized-post-quantum-encryption-standards)

## Alternatives considered

| Alternative | Why considered | Why rejected (for now) |
|-------------|----------------|------------------------|
| **Substrate / Polkadot SDK (Rust)** | Mature, Rust ecosystem, on-chain upgrades | Much larger integration surface for a small team; no native ML-DSA account path in the base stack; mobile-wallet ecosystem for our target flows is weaker than Cosmos (Kepler/CosmWasm-style tooling); retraining cost. Re-evaluate if the Cosmos PQ route stalls. |
| **Rollup on Ethereum (OP Stack / rollkit-style)** | Inherits Ethereum security/economics | Fee and confirmation UX inherits L1 settlement latency and congestion; sequencer operation adds a role we do not need pre-launch; PQ path is Ethereum-roadmap-dependent. Conflicts with the "predictable, sovereign, seconds-to-finality" requirement. |
| **Hand-rolled consensus (e.g. own BFT)** | Full control | Reinvents mature, audited consensus — explicitly discouraged by the assignment; multi-year audit burden. |
| **Fork of an existing Cosmos app chain** | Fast start | Risk of inheriting undocumented state/authorities; assignment requires a completely independent chain with no legacy baggage. |

## Consequences

- **Positive:** standard modules give accounts, transfers, staking/delegation,
  slashing, distribution, governance and in-place upgrades without custom code;
  the SDK v0.55 line provides a native path to ML-DSA account keys for the
  post-quantum milestone; large wallet/RPC tooling ecosystem.
- **Negative / risks:**
  - v0.55.x is young relative to v0.53 LTS; we mitigate by pinning exact
    patch releases, keeping the app module set minimal, and tracking upstream
    security advisories (see `docs/THREAT_MODEL.md`).
  - New APIs (store v2, block execution changes) mean some examples in the wild
    are stale; we rely on the SDK's own simapp as the compile-checked reference.
- **Non-goals:** no custom modules, no token sale/airdrop/bridge economics, no IBC
  in the first milestones, no WASM.

## Upgrade policy

- Patch-level dependency bumps: routine PR with changelog note.
- Minor/major SDK or CometBFT bumps: new ADR with migration analysis, then a
  governance-style review inside the team, then implementation.
- PQ features (ML-DSA accounts, etc.): stay in `experimental/` until explicitly
  approved; never enabled by default in devnet genesis.
