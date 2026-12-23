# VPS deployment package (Arta Quantum testnet)

**Status:** package only — nothing here deploys to any server by itself.
Target: a fresh **Ubuntu 24.04** VPS for the public testnet
(`arta-quantum-testnet-1`). Owner decision: the testnet runs on a new,
dedicated VPS; deployment happens later under a separate go-ahead.

## Contents

- `install-artad.sh` — root-run installer: creates the `artad` system user,
  installs a sha256-verified Go toolchain, builds `artad` from
  `artablok/arta-quantum` at the pinned `ART_QUANTUM_REF`, initializes the
  node home, optionally fetches + validates the published genesis, applies
  gas-price/seeds/peers settings and installs the systemd unit.
- `artad.service` — systemd unit for the node (hardened, restart on failure).
- `artad-sentry.service` — optional non-validating sentry in front of a
  validator.
- `.env.example` — every tunable; copy to `.env` (never commit a real one).

No secrets anywhere: validator mnemonics are created locally by the operator
and never pass through this package.

## Node install

```bash
sudo apt-get update && sudo apt-get install -y git curl jq build-essential
cp deploy/vps/.env.example deploy/vps/.env   # fill in MONIKER, CHAIN_ID, refs
sudo ./deploy/vps/install-artad.sh
sudo systemctl start artad
journalctl -u artad -f
```

## Validator onboarding

1. On the node (or offline), create the validator key — **mnemonic stays
   with the operator**:

   ```bash
   artad keys add validator --keyring-backend file --home /home/artad/.artad
   ```

2. Fund the validator account from the testnet faucet (see arta-wallet) and
   produce the gentx:

   ```bash
   artad genesis gentx validator 1000000000art \
     --chain-id arta-quantum-testnet-1 --keyring-backend file \
     --moniker <your-moniker> --min-self-delegation 1
   ```

3. Send the gentx to the coordinator; the coordinator collects gentxs into
   the published genesis (`artad genesis collect-gentxs`), re-validates with
   `testnet/build-testnet-genesis.sh --check`, and announces the final
   genesis + seeds before launch.

## Optional sentry

Copy `.env.example` to `/etc/artad/sentry.env` with distinct
`ARTD_HOME`/`P2P_LADDR` (e.g. home `~/.artad-sentry`, p2p `:26666`),
install `artad-sentry.service`, point the validator's
`priv_validator_laddr` at the sentry and set the sentry's
`persistent_peers` to the validator.
