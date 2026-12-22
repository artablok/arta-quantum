# Arta Quantum public testnet — genesis & node guide

**Status:** configuration only — nothing here starts a network. Chain identity:
`arta-quantum-testnet-1`. Denomination: `uarta` base / `ARTA` display,
**decimals = 6** (owner decision). The testnet snapshot is **not** final
economics or emission.

Genesis is **uarta-only and privilege-free**: no placeholder denoms
(`testtoken` et al. are stripped), no pre-seeded user balances — validator
stakes enter only through the gentx flow below. The only privileged
authority in genesis is the standard gov module account.

## Files

- `genesis-config.json` — single source of truth for chain ID, decimals and
  staking/slashing/gov/mint parameters (review this in PRs).
- `build-testnet-genesis.sh` — builds the neutral base genesis or validates
  an existing one.

## Build the base genesis

```bash
make build
./testnet/build-testnet-genesis.sh --out ./genesis.json
```

Validate any genesis (CI uses this):

```bash
./testnet/build-testnet-genesis.sh --check ./genesis.json
```

## Run a node (testnet)

1. Build or install `artad` (see repo README / `deploy/` package for VPS
   installs).
2. Initialize:

   ```bash
   artad init <your-moniker> --chain-id arta-quantum-testnet-1
   ```

3. Place the final genesis (after gentx collection) at
   `~/.artad/config/genesis.json`, set seeds/peers and minimum gas prices
   (`0.057uarta`) in `config.toml`/`app.toml`.
4. Start: `artad start`.

## Validator onboarding (gentx flow)

1. Create a validator key — mnemonic stays local, never committed:

   ```bash
   artad keys add validator --keyring-backend file
   ```

2. Self-delegate at least the configured minimum and produce a gentx
   (amounts in `uarta`; `min_self_delegation` is in `genesis-config.json`):

   ```bash
   artad genesis gentx validator 1000000000uarta \
     --chain-id arta-quantum-testnet-1 --keyring-backend file \
     --moniker <your-moniker> --min-self-delegation 1
   ```

3. Submit the generated `~/.artad/config/gentx/*.json` to the coordinator.
4. The coordinator merges gentxs into the base genesis via the standard
   `artad genesis collect-gentxs` flow, re-runs `--check`, and publishes the
   final genesis before launch.

## Devnet

The disposable 3-validator devnet (`make devnet-up`) is unchanged and
independent of this directory.
