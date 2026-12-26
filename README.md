# Arta Quantum

**An independent, post-quantum-ready blockchain by [Arta Blockchain LLC](https://github.com/artablok) — in active development.**

> **Status: experimental, in active development.** A public network with chain ID
> `arta-quantum-1` has produced blocks since 23 December 2026. On 26 December 2026
> its [public LCD endpoint](https://api.artaquantum.com/cosmos/base/tendermint/v1beta1/node_info)
> reported three active validators, `arta-val-1` to `arta-val-3`; the project
> website states that they are run by the team. Independent validators and public
> RPC access are not confirmed. There is **no independent security audit, no claim
> of token value, no final economics and no security guarantee**, expressed or
> implied.
>
> Arta Quantum is a completely new chain: no code, genesis, balances, keys or
> infrastructure is shared with any prior system.

## Why

Arta Quantum targets a simple product thesis: a sovereign proof-of-stake chain
whose default journey (mobile wallet, seconds-to-finality, transparent fees) is
built for long-lived accounts, with a rehearsed post-quantum migration path from
day one. See [`docs/MARKET_REQUIREMENTS.md`](docs/MARKET_REQUIREMENTS.md).

## Stack

Cosmos SDK v0.55.2 + CometBFT v0.40.1, Go 1.27.5 — decision and evidence in
[`docs/adr/ADR-001-chain-stack.md`](docs/adr/ADR-001-chain-stack.md).

Development parameters used by the devnet in this repository:

- binary: `artad`
- devnet chain ID: `arta-quantum-devnet-1`
- base denom: `art`; display: `ART` (decimals undecided)

## Repository layout

- `app/` — the chain application (standard Cosmos SDK modules only)
- `cmd/artad/` — node + CLI entrypoint
- `devnet/` — disposable 3-validator devnet scripts (synthetic keys)
- `experimental/` — isolated post-quantum research (not wired into the chain)
- `docs/` — requirements, ADRs, threat model, wallet integration, status
- `.github/workflows/` — economical CI (see `docs/CI_POLICY.md`)

## Quick start (Linux/WSL)

Prerequisites: Go 1.27.5 (sha256-verified install recommended; see
`devnet/README.md`), Git, ~10 GB free disk.

```bash
git clone https://github.com/artablok/arta-quantum.git
cd arta-quantum

# build the node/CLI
make build          # or: go build ./cmd/artad

# bring up a disposable 3-validator devnet with synthetic keys
make devnet-up

# run smoke tests (transfer, delegation, governance)
make devnet-smoke

# tear down and wipe all devnet data and keys
make devnet-down
```

## Documentation

- [Market requirements](docs/MARKET_REQUIREMENTS.md)
- [ADR-001 — chain stack](docs/adr/ADR-001-chain-stack.md)
- [Threat model](docs/THREAT_MODEL.md)
- [Wallet integration spec](docs/wallet-integration.md)
- [CI policy](docs/CI_POLICY.md)
- [Project status](docs/STATUS.md)
- [Blockers](docs/BLOCKERS.md)

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md). To report a vulnerability, follow
[SECURITY.md](SECURITY.md) — do **not** open public issues for security bugs.

## License

Apache-2.0, see [LICENSE](LICENSE). Copyright 2026 Arta Blockchain LLC.
