# Project status

**Owner:** Arta Blockchain LLC
**Last updated:** 2026-12-21 â€” all milestones implemented and merged

| Milestone | State | Notes |
|-----------|-------|-------|
| M0 â€” Market requirements | done | `docs/MARKET_REQUIREMENTS.md` (sources checked 2026-12-21) |
| M1 â€” Stack ADR + minimal chain | done | `docs/adr/ADR-001-chain-stack.md`; `artad` on SDK v0.55.2 + CometBFT v0.40.1 |
| M2 â€” Reproducible devnet + CI | done | 3-validator synthetic devnet; smoke tests PASS; economical CI green |
| M3 â€” PQ research (isolated) | done | vectors + stdlibâ‡„circl interop + measured benchmarks (`experimental/`) |
| M4 â€” Wallet integration spec | done | test-only spec `docs/wallet-integration.md` |

## What exists today

- Public repository `artablok/arta-quantum`, default branch `main`.
- Apache-2.0 license; security disclosure route; contribution and CI policies.
- `artad` binary: standard Cosmos SDK modules only; Bech32 prefix `arta`;
  devnet denom `art` (display `ART`, decimals undecided). No custom
  modules; the gov module account is the only privileged authority â€” no
  hidden admin or mint path.
- Disposable 3-validator devnet: `make devnet-up`, `make devnet-smoke`,
  `make devnet-down` (synthetic keys, artifacts wiped on teardown).
- Isolated PQ research in `experimental/` â€” not wired into the chain.

## Verified locally (WSL2 Ubuntu 24.04, go1.27.5)

- `go mod tidy`, `gofmt -l`, `go vet ./...`, `go build ./...`, `go test ./...` â€” all green.
- Devnet cycle (2026-12-21): chain `arta-quantum-devnet-1` produced blocks
  (~1.4 s/block); transfer 1,000,000 art included at height 14 (fee 5,000
  art, gas 87,548); delegation 50,000,000 art (shares 150000000.0);
  governance proposal #1 â†’ `PROPOSAL_STATUS_VOTING_PERIOD`.
- PQ benchmarks measured 2026-12-21 (see `experimental/README.md`).

## Hardening (2026-12-21, PR #5)

- Regression tests: Bech32 prefixes (config + app codecs round-trip), gov
  module authority round-trip across bank/staking/gov keepers.
- Devnet genesis is art-only (`testtoken` removed); smoke step asserts no
  foreign denoms in genesis or on-chain supply.
- Wallet spec corrected: `chain_id`/`account_number` are SignDoc fields
  (not AuthInfo); full synthetic SignDoc fixture added.
- PQ "deterministic vectors" renamed to fixed-seed round-trip tests; no
  external KAT, no conformance claims.
- `--print-mnemonic` defaults to false; devnet-smoke uploads smoke-report.txt
  as an artifact.
- Manual `devnet-smoke.yml` run on main: SUCCESS â€”
  https://github.com/artablok/arta-quantum/actions/runs/50890924661
  (art-only check PASS, transfer/delegation/governance PASS).

## Merge log

| PR | Content | Status |
|----|---------|--------|
| [#1](https://github.com/artablok/arta-quantum/pull/1) | M1â€“M2: minimal chain + devnet + CI | merged (squash) |
| [#2](https://github.com/artablok/arta-quantum/pull/2) | M3: PQ research, benchmarks | merged (squash) |
| [#3](https://github.com/artablok/arta-quantum/pull/3) | M4: wallet integration spec + CI path filters | merged (squash) |
| [#5](https://github.com/artablok/arta-quantum/pull/5) | Review hardening: prefix/authority tests, art-only genesis, SignDoc fixture | merged (squash) |
| [#6](https://github.com/artablok/arta-quantum/pull/6) | Fix executable bit on devnet scripts (CI runner) | merged (squash) |

## Testnet preparation (2026-12-22)

Owner decisions applied: decimals = 6; public testnet with clean genesis
(`arta-quantum-testnet-1`); faucet planned; VPS deploy later (scripts only);
new landing domain `artaquantum.*` (placeholder in code).

- PR #9: `testnet/` genesis config + build/validate scripts. Genesis is
  art-only (incl. `expedited_min_deposit`, `key_rotation_fee`), no user
  balances, decimals 6; CI validates build on every PR. Devnet untouched.
  Verified: build + check PASS locally and in CI.

- PR #11: `deploy/vps/` package — installer (sha256-verified Go, pinned
  build ref, genesis fetch+validate, systemd), hardened node/sentry units,
  .env.example (no secrets), README flow. CI bash-syntax check. Nothing
  deployed; VPS provision is owner-gated.

## Coin rename (2026-12-23, PR #14)

Coin Arta/ARTA/uarta -> Art/ART/art (6 decimals, min gas 0.057art) across
app, devnet, testnet genesis, deploy package and docs. NOT changed: bech32
prefix arta1..., chain-ids (arta-quantum-*), project name Arta Quantum,
repo names, domains. Verified: build/vet/test green; devnet cycle PASS;
testnet genesis art-only PASS. deploy/README.md accidental rebrand strings
(from the aborted branch) corrected in the same PR.

## Next owner-gated decisions

1. Final decimals/supply/economics (currently `art` test values only).
2. Any future public testnet / mainnet infrastructure.
3. Enabling ML-DSA account keys beyond research (requires review + new ADR).
4. IBC enablement timing.
