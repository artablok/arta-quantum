#!/usr/bin/env bash
# Arta Quantum devnet — stop validators and wipe ALL data and keys.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${SCRIPT_DIR}/.artifacts"
PIDS_FILE="${OUT}/artad.pids"

if [[ -f "${PIDS_FILE}" ]]; then
  while read -r pid; do
    kill "${pid}" >/dev/null 2>&1 || true
  done < "${PIDS_FILE}"
  rm -f "${PIDS_FILE}"
  sleep 1
fi

# Safety net: kill any stray artad processes using these homes.
pkill -f "artad start --home ${OUT}" >/dev/null 2>&1 || true

rm -rf "${OUT}"
echo "devnet stopped and all artifacts (keys, data, logs) wiped"
