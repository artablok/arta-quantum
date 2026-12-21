# Arta Quantum disposable devnet

A single-host, three-validator devnet with **synthetic, disposable keys** that
are generated at setup time and destroyed on teardown. Nothing here touches a
real network, real funds or production keys.

## Prerequisites

- Linux (or WSL2) with `go` 1.27.5, `make`, `curl`, `jq`, `bash`.
- The `artad` binary: `make build`.

## Commands

```bash
make devnet-up      # generate keys + genesis, start 3 validators
make devnet-smoke   # transfer + delegation + governance smoke tests
make devnet-down    # stop validators, wipe all keys and data
```

## What happens on `up`

1. `artad testnet init-files` creates three node homes under
   `devnet/.artifacts/node{0,1,2}` with fresh validator keys, gentx collection
   into a single genesis (chain ID `arta-quantum-devnet-1`, staking denom
   `uarta`).
2. Each validator is started as a background process (`artad start`), writing
   logs to `devnet/.artifacts/nodeN/artad.log`.
3. Ports: node0 RPC `26657`, node1 RPC `26659`, node2 RPC `26661` (CometBFT
   convention of `26656 + 2*i` for P2P).

## Smoke tests

`smoke.sh` waits for block production, then:

- queries account balances;
- sends a `uarta` transfer between two synthetic accounts and asserts balance change;
- delegates `uarta` to a validator and asserts delegation shares;
- submits a text governance proposal, deposits, votes and asserts the proposal
  is in voting/passed state;
- records block time and the transfer's time-to-inclusion in
   `devnet/.artifacts/smoke-report.txt`.

## Rules

- All keys are **synthetic and disposable**; never commit `devnet/.artifacts`.
- Devnet is not a public testnet. Do not connect real wallets with real value.
- `make devnet-down` must be run before sharing logs or the artifacts directory.
