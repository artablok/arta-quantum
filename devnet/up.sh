#!/usr/bin/env bash
# Arta Quantum disposable devnet — bring up 3 synthetic validators.
set -euo pipefail

CHAIN_ID="arta-quantum-devnet-1"
NUM_VALIDATORS=3
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ARTAD="${ARTAD:-${ROOT}/bin/artad}"
OUT="${SCRIPT_DIR}/.artifacts"

if [[ ! -x "${ARTAD}" ]]; then
  echo "artad binary not found at ${ARTAD}; run 'make build' first" >&2
  exit 1
fi

echo "==> wiping previous devnet artifacts"
"${ROOT}/devnet/down.sh" >/dev/null 2>&1 || true
rm -rf "${OUT}"
mkdir -p "${OUT}"

echo "==> generating genesis + validator keys (synthetic, disposable)"
"${ARTAD}" testnet init-files \
  --validator-count "${NUM_VALIDATORS}" \
  --chain-id "${CHAIN_ID}" \
  --output-dir "${OUT}" \
  --node-dir-prefix node \
  --node-daemon-home artad \
  --keyring-backend test \
  --staking-denom uarta \
  --minimum-gas-prices 0uarta \
  --commit-timeout 1s \
  --single-host

echo "==> normalizing genesis denominations to uarta (gov min deposit, mint, crisis)"
for i in $(seq 0 $((NUM_VALIDATORS - 1))); do
  GENESIS="${OUT}/node${i}/artad/config/genesis.json"
  jq '
    .app_state.staking.params.bond_denom = "uarta" |
    .app_state.gov.params.min_deposit = [{"denom":"uarta","amount":"10000000"}] |
    .app_state.mint.params.mint_denom = "uarta" |
    .app_state.crisis.constant_fee = {"denom":"uarta","amount":"1000"}
  ' "${GENESIS}" > "${GENESIS}.tmp" && mv "${GENESIS}.tmp" "${GENESIS}"
done

PIDS_FILE="${OUT}/artad.pids"
: > "${PIDS_FILE}"

for i in $(seq 0 $((NUM_VALIDATORS - 1))); do
  NODE_HOME="${OUT}/node${i}/artad"
  echo "==> starting validator ${i} (home: ${NODE_HOME})"
  nohup "${ARTAD}" start --home "${NODE_HOME}" \
    > "${NODE_HOME}/../artad.log" 2>&1 &
  echo $! >> "${PIDS_FILE}"
done

echo "==> waiting for first blocks on node0 (rpc 26657)"
for attempt in $(seq 1 60); do
  H=$(curl -s http://127.0.0.1:26657/status | jq -r '.result.sync_info.latest_block_height // empty' 2>/dev/null || true)
  if [[ -n "${H}" && "${H}" != "0" ]]; then
    echo "==> devnet is producing blocks (height ${H})"
    echo "chain-id: ${CHAIN_ID}"
    echo "validators: ${NUM_VALIDATORS} (synthetic keys, never commit these homes)"
    exit 0
  fi
  sleep 2
done

echo "ERROR: devnet did not produce blocks within ~2 minutes; see logs:" >&2
for i in $(seq 0 $((NUM_VALIDATORS - 1))); do
  echo "--- node${i} ---" >&2
  tail -n 20 "${OUT}/node${i}/artad.log" >&2 || true
done
exit 1
