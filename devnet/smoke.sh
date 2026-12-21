#!/usr/bin/env bash
# Arta Quantum devnet — smoke tests: transfer, delegation, governance.
set -euo pipefail

CHAIN_ID="arta-quantum-devnet-1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ARTAD="${ARTAD:-${ROOT}/bin/artad}"
OUT="${SCRIPT_DIR}/.artifacts"
REPORT="${OUT}/smoke-report.txt"

NODE0="${OUT}/node0/artad"
NODE1="${OUT}/node1/artad"
RPC0="http://127.0.0.1:26657"

die() { echo "SMOKE FAIL: $*" >&2; exit 1; }
jqget() { jq -r "$1" <<<"$2"; }

command -v jq >/dev/null || die "jq is required"
[[ -x "${ARTAD}" ]] || die "artad binary missing; run make devnet-up first"
[[ -d "${NODE0}" ]] || die "devnet not initialized; run make devnet-up first"

height() { curl -s "${RPC0}/status" | jq -r '.result.sync_info.latest_block_height'; }
HEIGHT0=$(height) || die "node0 rpc not reachable"
[[ "${HEIGHT0}" != "0" && -n "${HEIGHT0}" ]] || die "devnet not producing blocks"

{
  echo "Arta Quantum devnet smoke report"
  echo "date: $(date -u +%FT%TZ)"
  echo "chain-id: ${CHAIN_ID}"
  echo "height at start: ${HEIGHT0}"
} > "${REPORT}"

echo "==> 0/5 no foreign denoms (uarta-only chain)"
FOREIGN_GENESIS=$(jq -r '[.app_state.bank.balances[].coins[].denom] | unique | .[]' "${NODE0}/config/genesis.json" | grep -v '^uarta$' || true)
[[ -z "${FOREIGN_GENESIS}" ]] || die "genesis contains foreign denoms: ${FOREIGN_GENESIS}"
FOREIGN_SUPPLY=$("${ARTAD}" query bank total --home "${NODE0}" --output json | jq -r '.supply[].denom' | grep -v '^uarta$' || true)
[[ -z "${FOREIGN_SUPPLY}" ]] || die "chain supply contains foreign denoms: ${FOREIGN_SUPPLY}"
echo "denoms: genesis + on-chain supply are uarta-only" | tee -a "${REPORT}"

ADDR0=$("${ARTAD}" keys show node0 -a --keyring-backend test --home "${NODE0}")
ADDR1=$("${ARTAD}" keys show node1 -a --keyring-backend test --home "${NODE1}")
VAL0=$("${ARTAD}" keys show node0 -a --bech val --keyring-backend test --home "${NODE0}")
BAL0_BEFORE=$("${ARTAD}" query bank balances "${ADDR0}" --home "${NODE0}" --output json | jq -r '.balances[] | select(.denom=="uarta") | .amount')

{
  echo "synthetic sender: ${ADDR0}"
  echo "synthetic receiver: ${ADDR1}"
} >> "${REPORT}"

echo "==> 1/5 bank transfer 1000000uarta (fee 5000uarta)"
TX_OUT=$("${ARTAD}" tx bank send "${ADDR0}" "${ADDR1}" 1000000uarta \
  --home "${NODE0}" --keyring-backend test \
  --chain-id "${CHAIN_ID}" --fees 5000uarta --gas auto --gas-adjustment 1.3 \
  --broadcast-mode sync --yes --output json)
TXHASH=$(jqget '.txhash' "${TX_OUT}")
[[ -n "${TXHASH}" && "${TXHASH}" != "null" ]] || die "no txhash from transfer: ${TX_OUT}"

for i in $(seq 1 30); do
  if "${ARTAD}" query tx "${TXHASH}" --home "${NODE0}" --output json >/tmp/arta_tx.json 2>/dev/null; then break; fi
  sleep 2
done
TX_HEIGHT=$(jqget '.height' "$(cat /tmp/arta_tx.json)")
TX_CODE=$(jqget '.code' "$(cat /tmp/arta_tx.json)")
[[ "${TX_CODE}" == "0" ]] || die "transfer failed with code ${TX_CODE}: $(cat /tmp/arta_tx.json)"
echo "transfer included at height ${TX_HEIGHT} (submitted at ~${HEIGHT0})" | tee -a "${REPORT}"

BAL1_AFTER=$("${ARTAD}" query bank balances "${ADDR1}" --home "${NODE0}" --output json | jq -r '.balances[] | select(.denom=="uarta") | .amount')
echo "receiver balance now: ${BAL1_AFTER} uarta" | tee -a "${REPORT}"

echo "==> 2/5 delegate 50000000uarta to ${VAL0}"
DEL_OUT=$("${ARTAD}" tx staking delegate "${VAL0}" 50000000uarta \
  --from node0 --home "${NODE0}" --keyring-backend test \
  --chain-id "${CHAIN_ID}" --fees 5000uarta --gas auto --gas-adjustment 1.3 \
  --broadcast-mode sync --yes --output json)
DELHASH=$(jqget '.txhash' "${DEL_OUT}")
[[ -n "${DELHASH}" && "${DELHASH}" != "null" ]] || die "no txhash from delegate"
sleep 6
DEL_TX=$("${ARTAD}" query tx "${DELHASH}" --home "${NODE0}" --output json) || die "delegate tx not found"
[[ "$(jqget '.code' "${DEL_TX}")" == "0" ]] || die "delegate failed"
SHARES=$("${ARTAD}" query staking delegation "${ADDR0}" "${VAL0}" --home "${NODE0}" --output json | jq -r '.delegation_response.delegation.shares')
echo "delegation shares: ${SHARES}" | tee -a "${REPORT}"

echo "==> 3/5 governance: submit + vote"
cat > /tmp/arta_prop.json <<'JSON'
{
  "title": "devnet smoke proposal",
  "summary": "synthetic devnet smoke test; no effect",
  "metadata": "ipfs://devnet-smoke",
  "deposit": "10000000uarta",
  "messages": []
}
JSON
PROP_OUT=$("${ARTAD}" tx gov submit-proposal /tmp/arta_prop.json \
  --from node0 --home "${NODE0}" --keyring-backend test \
  --chain-id "${CHAIN_ID}" --fees 5000uarta --gas auto --gas-adjustment 1.3 \
  --broadcast-mode sync --yes --output json)
PROPHASH=$(jqget '.txhash' "${PROP_OUT}")
sleep 6
PROP_TX=$("${ARTAD}" query tx "${PROPHASH}" --home "${NODE0}" --output json) || die "proposal tx not found"
[[ "$(jqget '.code' "${PROP_TX}")" == "0" ]] || die "submit-proposal failed: ${PROP_TX}"
PROP_ID=$(jq -r '.events[] | select(.type=="submit_proposal") | .attributes[] | select(.key=="proposal_id") | .value' <<<"${PROP_TX}" | head -1)
[[ -n "${PROP_ID}" ]] || die "could not find proposal_id"

VOTE_OUT=$("${ARTAD}" tx gov vote "${PROP_ID}" yes \
  --from node0 --home "${NODE0}" --keyring-backend test \
  --chain-id "${CHAIN_ID}" --fees 5000uarta --gas auto --gas-adjustment 1.3 \
  --broadcast-mode sync --yes --output json)
VOTEHASH=$(jqget '.txhash' "${VOTE_OUT}")
sleep 6
VOTE_TX=$("${ARTAD}" query tx "${VOTEHASH}" --home "${NODE0}" --output json) || die "vote tx not found"
[[ "$(jqget '.code' "${VOTE_TX}")" == "0" ]] || die "vote failed"
PROP_STATUS=$("${ARTAD}" query gov proposal "${PROP_ID}" --home "${NODE0}" --output json | jq -r '.proposal.status')
echo "proposal ${PROP_ID} status: ${PROP_STATUS}" | tee -a "${REPORT}"

echo "==> 4/5 block timing"
H1=$(curl -s "${RPC0}/block?height=${HEIGHT0}" | jq -r '.result.block.header.time')
LATEST=$(height)
H2=$(curl -s "${RPC0}/block?height=${LATEST}" | jq -r '.result.block.header.time')
echo "sample block times: ${H1} (h${HEIGHT0}), ${H2} (h${LATEST})" | tee -a "${REPORT}"

HEIGHT_END=$(height)
{
  echo "height at end: ${HEIGHT_END}"
  echo "RESULT: PASS"
} | tee -a "${REPORT}"
echo "smoke report written to ${REPORT}"
