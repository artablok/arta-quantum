# Arta Quantum — Market Requirements

**Owner:** Arta Blockchain LLC
**Status:** draft for development planning (pre-code)
**Last verified against sources:** 2026-12-21

This document defines *why* Arta Quantum should exist before we build it. It is
not a token sale document, contains no supply or price commitments, and does not
describe a live network. All statements are tagged:

- **[fact]** — verified against a primary source cited below, checked 2026-12-21.
- **[assumption]** — a working hypothesis to be validated during development.
- **[choice]** — a design decision made by Arta Blockchain, revisable via ADR.

---

## 1. Problem statement

Users and businesses that want to hold and move value long-term face three
structural problems on incumbent networks:

1. **Predictability.** Confirmation time and fee levels fluctuate with network
   congestion, which makes consumer payments and treasury operations
   unpredictable. Ethereum L1 finality is epoch-based (12-second slots, ~2-epoch
   finalization via Casper-FFG checkpoints) **[fact]**, and L2s inherit
   settlement and sequencer-dependence trade-offs. **[fact/assumption]**
2. **Mobile-first reality.** Most users worldwide interact with crypto through
   phones, but many networks and their tooling are designed for desktop node
   operation. Wallets become thin, trusted RPC clients with poor offline
   capability and painful key backup. **[assumption]**
3. **Long-horizon security.** Signatures protecting accounts today (ECDSA on
   secp256k1 / Ed25519 / EdDSA) will not survive a cryptographically relevant
   quantum computer. NIST finalized FIPS 203 (ML-KEM), FIPS 204 (ML-DSA) and
   FIPS 205 (SLH-DSA) in August 2024 as quantum-resistant standards and urges
   immediate integration planning. **[fact]** Any account created today may need
   to be re-keyed under adversarial conditions later, so key migration must be a
   first-class, tested workflow — not a governance afterthought. **[choice]**

Arta Quantum's product thesis: **a sovereign proof-of-stake chain whose default
user journey (mobile wallet, few-second finality, transparent fees) is
designed for long-lived accounts, with a credible, rehearsed post-quantum
migration path built in from day one — not retrofitted.**

## 2. Audiences and their requirements

### 2.1 End users (via Arta Wallet)

| ID | Requirement | Rationale / source |
|----|-------------|--------------------|
| U1 | Transfer funds with **finality in seconds** (target: < 10 s on devnet; TBD for production) | BFT consensus gives single-block finality once 2/3+ validators sign; Cosmos ecosystem advertises fast finality as a core property. **[fact]** Target value is a devnet test goal, not a published network promise. **[choice]** |
| U2 | **Fee displayed before signing**, stable and low enough for consumer payments (target: predictable fee curve, exact economics undecided) | Fee estimation must be local and deterministic; no surprise spikes. Exact minimum fee is a parameter choice validated in devnet. **[choice]** |
| U3 | **Simple send and stake/delegate** flows in the mobile wallet, with clear validator info | Delegation is the main passive-participation path on PoS chains. **[fact]** |
| U4 | **Account recovery / key migration** flow that survives device loss, including future re-keying to PQ signatures | NIST PQ standards are final. **[fact]** Migration UX must be designed before PQ keys are enabled. **[choice]** |
| U5 | Scam and phishing resistance: address display, memo warnings, known-destination hints, transaction simulation before signing | Wallet-side mitigations; chain provides simulation and deterministic state access. **[choice]** |

### 2.2 Wallets (Arta Wallet and third parties)

| ID | Requirement | Rationale |
|----|-------------|-----------|
| W1 | Stable **Bech32 account prefix**, chain registry metadata, and a documented minimum API set (queries, tx broadcast, fee estimation) | See `docs/wallet-integration.md`. **[choice]** |
| W2 | Standard transaction envelope and signing modes so a wallet can support Arta Quantum with existing Cosmos-SDK integration code | Cosmos SDK is the most widely deployed L1 framework (200+ production chains claimed by vendor docs). **[fact — vendor claim, to be validated]** |
| W3 | Deterministic chain-ID validation and human-readable error surfaces | Prevents wrong-network signing, a top user-loss cause. **[choice]** |

### 2.3 Developers

| ID | Requirement | Rationale |
|----|-------------|-----------|
| D1 | Standard module set (accounts, bank, staking, distribution, gov, upgrade) — no custom modules unless a documented requirement cannot be met | Minimizes audit surface; standard modules are the most reviewed code in the ecosystem. **[choice]** |
| D2 | Reproducible local devnet in one command with synthetic keys | Fast onboarding; no owner credentials needed. **[choice]** |
| D3 | Versioned, documented APIs (gRPC/REST via gateway, Tendermint RPC) and OpenAPI where the framework provides it | Framework-standard. **[fact]** |
| D4 | Clean upgrade path (in-place software upgrades via governance) so integrations do not break at upgrades | Upgrade module is standard. **[fact]** |

### 2.4 Businesses and validators

| ID | Requirement | Rationale |
|----|-------------|-----------|
| B1 | Low validator operating cost (commodity hardware; no GPU/TPU) | CometBFT chains run on modest servers; we keep the validator set small in devnet. **[fact/assumption]** |
| B2 | Transparent staking economics: delegation, rewards, slashing rules visible in genesis and parameters | Slashing/distribution are standard modules; all parameters public. **[fact]** |
| B3 | Governance-controlled parameter changes and chain upgrades | Standard gov + upgrade modules; no hidden admin keys. **[choice]** |
| B4 | Interoperability optionality (IBC or bridges) **after** the core chain is stable | IBC is the standard Cosmos interoperability layer. **[fact]** Out of scope for the first milestones. **[choice]** |

## 3. Competitive position (checked 2026-12-21)

| Ecosystem | Confirmed strengths (primary sources) | Gaps Arta Quantum targets |
|-----------|----------------------------------------|---------------------------|
| **Ethereum + L2s** | Deepest DeFi liquidity; PoS finality ~2 epochs (Casper-FFG checkpoints, 12 s slots). [Ethereum PoS docs](https://ethereum.org/en/developers/docs/consensus-mechanisms/pos/) | Base-layer confirmation measured in minutes; L2 UX adds sequencer/finality layers; fee predictability depends on L1 congestion. PQ migration is a long-horizon research roadmap, not a shipped account feature. **[fact/assumption — see Ethereum PQ roadmap references in ADR-001]** |
| **Solana** | Very fast slot times (~400 ms class), single global state; strong consumer-app ecosystem. **[assumption — vendor-documented figure, re-verify against solana.com docs before external use]** | Hardware requirements for validators are higher than BFT-chains; finality model and fee markets differ from account-based BFT chains; PQ story is roadmap-level. **[assumption]** |
| **Cosmos-based chains** | Modular SDK, instant BFT finality, sovereign chains, IBC interoperability; 200+ chains claimed in production. [Cosmos docs](https://docs.cosmos.network/) | Fragmented UX across chains; per-chain fee tokens; PQ account support only beginning to land in the SDK (v0.55 line adds ML-DSA account key support — see ADR-001 evidence). |
| **Arta Quantum (this project)** | Mobile-first wallet, single-block BFT finality on standard Cosmos stack, standard modules, **native PQ-account readiness via SDK v0.55 + explicit migration rehearsal plan** | New, unaudited, no ecosystem yet — honest status: in development. |

We deliberately do **not** claim TPS numbers, user counts, or cost figures we cannot
test; devnet measurements will populate a results table in `docs/STATUS.md` as
they are produced.

## 4. Post-quantum value proposition (research-gated)

- NIST FIPS 203/204/205 are final (Aug 2024); NIST urges integration to start
  now. [NIST announcement](https://www.nist.gov/news-events/news/2024/08/nist-releases-first-3-finalized-post-quantum-encryption-standards) **[fact]**
- Cosmos SDK v0.55 + CometBFT v0.40 line introduces post-quantum account key
  support (ML-DSA-65); ecosystem adoption is early. **[fact — see ADR-001
  evidence links]** We will treat PQ features as research/experimental until
  reviewed; no "quantum-proof" claims. **[choice]**

## 5. Measurable acceptance criteria (devnet-verifiable)

| Metric | Devnet target | How verified |
|--------|---------------|--------------|
| Time to finality for a transfer | < 10 s | smoke test script measures block inclusion + finality |
| Fee for a simple transfer | deterministic, displayed pre-sign | wallet spec vectors + CLI query |
| Devnet setup from clean Linux | < 15 min, one command | README walkthrough in CI-manual job |
| Delegation round-trip | works via CLI + documented | smoke test |
| Governance proposal flow | works end-to-end on devnet | smoke test |
| PQ migration rehearsal | documented, test-vectored | experimental/ research output |

## 6. Open questions (consolidated)

1. Final decimals/supply/economics — intentionally undecided; owner-gated.
2. Production validator set size and hardware profile — devnet first.
3. Whether to enable ML-DSA accounts in a future testnet — gated on research review.
4. IBC enablement timing — after core stability.
