# Project status

**Owner:** Arta Blockchain LLC
**Last updated:** 2026-12-21 (Milestones 0–2 implemented; PR review in progress)

| Milestone | State | Notes |
|-----------|-------|-------|
| M0 — Market requirements | done | `docs/MARKET_REQUIREMENTS.md` (sources checked 2026-12-21) |
| M1 — Stack ADR + minimal chain | done | `docs/adr/ADR-001-chain-stack.md`; `artad` builds on SDK v0.55.2 + CometBFT v0.40.1 |
| M2 — Reproducible devnet + CI | done | 3-validator synthetic devnet + smoke tests PASS locally; economical CI per `docs/CI_POLICY.md` |
| M3 — PQ research (isolated) | done | vectors, interop, measured benchmarks (PR #2) | `experimental/` vectors/benchmarks written; benchmark numbers being measured |
| M4 — Wallet integration spec | in progress | test-only spec: wallet-integration.md | |

## What exists today

- Public repository `artablok/arta-quantum`, default branch `main`.
- Apache-2.0 license; security disclosure route; contribution and CI policies.
- `artad` binary: standard modules only (auth, bank, staking, distribution,
  slashing, gov, upgrade, evidence, mint, feegrant, authz, consensus, epochs,
  genutil, vesting). Bech32 prefix `arta`; devnet denom `uarta` (display
  `ARTA`, decimals undecided). No custom modules, no hidden admin: the gov
  module account is the only privileged authority.
- Disposable 3-validator devnet: `make devnet-up`, `make devnet-smoke`,
  `make devnet-down` (synthetic keys, all artifacts wiped on teardown).

## Verified locally (WSL2 Ubuntu 24.04, go1.27.5)

- `go mod tidy`, `gofmt -l`, `go vet ./...`, `go build ./...`, `go test ./...` — all green.
- Devnet cycle (2026-12-21): chain `arta-quantum-devnet-1` produced blocks
  (~1.4 s/block); transfer 1,000,000 uarta included at height 14 (fee 5,000
  uarta, gas 87,548); delegation 50,000,000 uarta (shares 150000000.0);
  governance proposal #1 submitted + voted → `PROPOSAL_STATUS_VOTING_PERIOD`.
  Full report: `devnet/.artifacts/smoke-report.txt` (regenerate via smoke).

## Merge log

| PR | Branch | Content | Status |
|----|--------|---------|--------|
