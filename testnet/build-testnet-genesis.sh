#!/usr/bin/env bash
# Build or validate the Arta Quantum public testnet genesis.
#
#   build:   ./build-testnet-genesis.sh --out <file>
#   check:   ./build-testnet-genesis.sh --check <file>   (validate an existing genesis)
#
# The genesis is uarta-only (no placeholder denoms, no privileged balances).
# Validator accounts are added by the gentx workflow described in README.md;
# this script only produces the neutral base state.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ARTAD="${ARTAD:-${ROOT}/bin/artad}"
CONFIG="${SCRIPT_DIR}/genesis-config.json"
CHAIN_ID="$(jq -r '.chainId' "${CONFIG}")"
BASE_DENOM="$(jq -r '.denom.base' "${CONFIG}")"
DECIMALS="$(jq -r '.denom.decimals' "${CONFIG}")"

die() { echo "ERROR: $*" >&2; exit 1; }

[[ -x "${ARTAD}" ]] || die "artad not found at ${ARTAD}; run 'make build' first"
[[ "${DECIMALS}" == "6" ]] || die "decimals must be 6 per owner decision"

cmd=""
out=""
check_file=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --out) cmd="build"; out="$2"; shift 2 ;;
    --check) cmd="check"; check_file="$2"; shift 2 ;;
    *) die "unknown argument $1" ;;
  esac
done
[[ -n "${cmd}" ]] || die "usage: $0 --out <file> | --check <file>"

validate_genesis() {
  local genesis="$1"
  jq -e '.chain_id != ""' "${genesis}" >/dev/null || die "missing chain_id"

  # uarta-only: every coin denomination anywhere in genesis must be uarta.
  local display foreign
  display=$(jq -r '.denom.display' "${CONFIG}")
  foreign=$(jq -r '
    [.. | objects | .denom? // empty] + [.. | objects | .amount? // empty | objects | .denom? // empty]
    | unique | .[]' "${genesis}" | grep -vE "^(${BASE_DENOM}|${display})$" || true)
  [[ -z "${foreign}" ]] || die "foreign denoms in genesis: ${foreign}"

  # No privileged balances: only module accounts may hold coins at genesis.
  local holders
  holders=$(jq -r '[.app_state.bank.balances[].address] | unique | .[]' "${genesis}")
  local bad=""
  while read -r addr; do
    case "${addr}" in
      arta1*) bad="${bad} ${addr}" ;;
    esac
  done <<< "${holders}"
  [[ -z "${bad}" ]] || die "unexpected user balances in genesis:${bad}"

  # Parameter spot checks against genesis-config.json.
  local bond maxvals mint denom_dec
  bond=$(jq -r '.app_state.staking.params.bond_denom' "${genesis}")
  maxvals=$(jq -r '.app_state.staking.params.max_validators' "${genesis}")
  mint=$(jq -r '.app_state.mint.params.mint_denom' "${genesis}")
  denom_dec=$(jq -r --arg d "${BASE_DENOM}" '.app_state.bank.denom_metadata[]? | select(.base == $d) | .display' "${genesis}")
  [[ "${bond}" == "${BASE_DENOM}" ]] || die "bond_denom != ${BASE_DENOM}"
  [[ "${maxvals}" == "$(jq -r '.staking.max_validators' "${CONFIG}")" ]] || die "max_validators mismatch"
  [[ "${mint}" == "${BASE_DENOM}" ]] || die "mint_denom != ${BASE_DENOM}"
  [[ "${denom_dec}" == "$(jq -r '.denom.display' "${CONFIG}")" ]] || die "denom metadata missing for ${BASE_DENOM}"
}

if [[ "${cmd}" == "check" ]]; then
  [[ -f "${check_file}" ]] || die "genesis file not found: ${check_file}"
  jq -e --arg c "${CHAIN_ID}" '.chain_id == $c' "${check_file}" >/dev/null \
    || die "chain_id mismatch (expected ${CHAIN_ID})"
  validate_genesis "${check_file}"
  echo "genesis OK: ${check_file} (chain ${CHAIN_ID}, ${BASE_DENOM}-only, decimals ${DECIMALS})"
  exit 0
fi

TMP_HOME=$(mktemp -d)
trap 'rm -rf "${TMP_HOME}"' EXIT

"${ARTAD}" init arta-testnet-seed --chain-id "${CHAIN_ID}" --home "${TMP_HOME}" >/dev/null 2>&1
GENESIS="${TMP_HOME}/config/genesis.json"

# --- normalize denominations and parameters from genesis-config.json ---
jq --slurpfile cfg "${CONFIG}" '
  ($cfg[0]) as $c |
  .chain_id = $c.chainId |
  .app_state.staking.params.bond_denom = $c.staking.bond_denom |
  .app_state.staking.params.max_validators = $c.staking.max_validators |
  .app_state.staking.params.unbonding_time = $c.staking.unbonding_time |
  .app_state.staking.params.historical_entries = $c.staking.historical_entries |
  .app_state.staking.params.min_self_delegation = $c.staking.min_self_delegation |
  .app_state.staking.params.key_rotation_fee = $c.staking.key_rotation_fee |
  .app_state.slashing.params.signed_blocks_window = $c.slashing.signed_blocks_window |
  .app_state.slashing.params.min_signed_per_window = $c.slashing.min_signed_per_window |
  .app_state.slashing.params.downtime_jail_duration = $c.slashing.downtime_jail_duration |
  .app_state.slashing.params.slash_fraction_double_sign = $c.slashing.slash_fraction_double_sign |
  .app_state.slashing.params.slash_fraction_downtime = $c.slashing.slash_fraction_downtime |
  .app_state.gov.params.min_deposit = $c.gov.min_deposit |
  .app_state.gov.params.expedited_min_deposit = $c.gov.expedited_min_deposit |
  .app_state.gov.params.max_deposit_period = $c.gov.max_deposit_period |
  .app_state.gov.params.voting_period = $c.gov.voting_period |
  .app_state.gov.params.quorum = $c.gov.quorum |
  .app_state.gov.params.threshold = $c.gov.threshold |
  .app_state.gov.params.veto_threshold = $c.gov.veto_threshold |
  .app_state.mint.params.mint_denom = $c.mint.mint_denom |
  .app_state.crisis.constant_fee = $c.crisis.constant_fee |
  # uarta-only balances: drop any placeholder balances, keep module accounts empty
  .app_state.bank.balances = [] |
  .app_state.bank.denom_metadata = [{
    description: "Arta Quantum testnet uarta",
    denom_units: [
      { denom: $c.denom.base, exponent: 0, aliases: [] },
      { denom: $c.denom.display, exponent: $c.denom.decimals, aliases: [] }
    ],
    base: $c.denom.base,
    display: $c.denom.display,
    name: "Arta Quantum Testnet Uarta",
    symbol: $c.denom.display
  }] |
  .app_state.genutil.gen_txs = []
' "${GENESIS}" > "${GENESIS}.tmp" && mv "${GENESIS}.tmp" "${GENESIS}"

validate_genesis "${GENESIS}"
mkdir -p "$(dirname "${out}")"
cp "${GENESIS}" "${out}"
echo "genesis written to ${out}"
echo "next: validators produce gentxs (see testnet/README.md), then collect into this genesis"
