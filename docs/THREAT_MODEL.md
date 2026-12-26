# Arta Quantum — Threat Model (initial)

**Owner:** Arta Blockchain LLC
**Scope:** Arta Quantum devnet and repository infrastructure. The public network
`arta-quantum-1` is not yet assessed here (see section 7).
**Status:** living document, updated per milestone.

## 1. Assets

1. **User funds** on devnet (synthetic value only — real funds are out of scope).
2. **Validator consensus keys** (CometBFT validator signing keys).
3. **Account keys** (secp256k1 today; future PQ keys).
4. **Chain integrity**: no unauthorized mint, no hidden admin, no forged finality.
5. **Repository integrity**: source, CI workflows, releases.
6. **User trust**: accurate public wording (no exaggerated security claims).

## 2. Adversaries

- External: opportunistic attackers (key theft, RPC spoofing, supply chain),
  organized attackers targeting public-network value, **future adversaries with
  cryptographically relevant quantum computers** (harvest-now/decrypt-later).
- Internal (bounded): a compromised maintainer machine or token.

## 3. Trust boundaries

- Wallet ↔ node RPC (untrusted network; wallet must validate chain ID).
- Node ↔ node P2P (CometBFT authenticated channels; libp2p surface).
- CI runner ↔ repository (GitHub-hosted runners only; `contents: read`).
- Devnet operators ↔ devnet artifacts (keys generated at setup, never committed).

## 4. Top risks and mitigations

| # | Risk | Severity | Mitigation |
|---|------|----------|------------|
| R1 | Theft of devnet/validator keys → forged blocks or transfers | High | Devnet only: synthetic, disposable keys; regenerable devnet; no real value at stake; keys live only in local `.gitignore`d dirs |
| R2 | Secret committed to git (keys, tokens) | High | `.gitignore` rules, CI secret scanning (GitHub built-in), no secrets in repo policy, disposable keys only |
| R3 | Compromised dependency (Go module, action) | High | Pinned versions + `go.sum`; actions pinned by SHA; minimal third-party actions; review workflow permissions; `contents: read` |
| R4 | Malicious PR exfiltrating CI secrets via `pull_request_target` | High | Never use `pull_request_target` for untrusted code; forks get no secrets by default |
| R5 | Quantum adversary breaks ECDSA later → forged signatures against recorded pubkeys | High (long-term) | PQ migration path: SDK v0.55 native ML-DSA account support (research milestone); user-level re-keying flow designed in wallet spec; no premature "quantum-proof" claims |
| R6 | Hidden admin/mint path in genesis or modules | High | Standard modules only; genesis validation documented; module authorities reviewed (gov module is the only privileged account) |
| R7 | RPC/API spoofing or eclipse of light clients | Medium | Wallet validates chain ID + verifies proofs where applicable; documented endpoint requirements |
| R8 | Validator downtime / slashing misconfiguration | Medium | Devnet smoke tests exercise delegation/slashing params; small validator set |
| R9 | Supply-chain in released binary | Medium | Reproducible build instructions; hashes documented where practical |
| R10 | Social/phishing losses (user sends to scam address) | Medium | Wallet-side warnings (see `docs/wallet-integration.md`); out of chain's control |

## 5. PQ-specific notes

- Store-now/decrypt-later: any public key revealed today must be replaceable.
  Arta Quantum therefore treats **account re-keying as a first-class, tested
  workflow** (research milestone produces test vectors).
- ML-DSA-65 parameter facts used for planning (from public specs): ~1,952-byte
  public keys, ~3,309-byte signatures — large payloads affect blocks, bandwidth
  and mobile UX; measured in `experimental/`.
- ML-KEM (FIPS 203) is for encryption/key establishment (e.g. wallet↔dApp
  session encryption), **not** a transaction-signature replacement.

## 6. Out of scope for this revision

- Economic attacks on the public network (the devnet has nothing at stake).
- Bridge/IBC attacks (not enabled).
- Smart-contract layer (no WASM/EVM).

## 7. Public network `arta-quantum-1` — assessment pending

A public network has produced blocks since 23 December 2026. On 26 December 2026
its LCD endpoint reported three active validators, `arta-val-1` to `arta-val-3`;
the project website states that they are run by the team.

The devnet mitigations above do not carry over to it. In particular, "synthetic,
disposable keys" and "no real value at stake" describe the devnet only. Open for
the public network:

- custody, backup and rotation of the validator and account keys;
- one operator controlling the validator set: halting, censorship and
  coordinated key loss are not mitigated by independent validators;
- exposure of the public LCD endpoint and its reverse proxy;
- the initial allocation, inflation parameters and governance control;
- incident response and an independent security audit.

Until these are assessed, no security guarantee applies to the public network.
