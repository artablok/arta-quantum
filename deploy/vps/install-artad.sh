#!/usr/bin/env bash
# Install an Arta Quantum node on a clean Ubuntu 24.04 VPS.
#
# Usage (as root):
#   cp .env.example .env && edit .env
#   ./install-artad.sh
#
# The script: creates the artad user, installs a pinned Go toolchain
# (sha256-verified), builds artad from artablok/arta-quantum at the pinned
# ref, installs the systemd unit and (optionally) fetches the testnet
# genesis. It never asks for or stores mnemonics — key material is created
# by the operator afterwards (see deploy/README.md).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"
if [[ -f "${ENV_FILE}" ]]; then
  # shellcheck disable=SC1090
  source "${ENV_FILE}"
fi

: "${MONIKER:?set MONIKER in .env}"
: "${CHAIN_ID:?set CHAIN_ID in .env}"
: "${GO_VERSION:=1.27.5}"
: "${ARTA_QUANTUM_REF:=main}"
: "${ARTAD_HOME:=/home/artad/.artad}"
: "${MIN_GAS_PRICES:=0.057uarta}"

if [[ "$(id -u)" != "0" ]]; then
  echo "run as root" >&2
  exit 1
fi

echo "==> creating artad user"
if ! id -u artad >/dev/null 2>&1; then
  useradd --system --create-home --shell /usr/sbin/nologin artad
fi

echo "==> installing Go ${GO_VERSION}"
GO_TARBALL="go${GO_VERSION}.linux-amd64.tar.gz"
GO_SHA_URL="https://go.dev/dl/${GO_TARBALL}.sha256"
curl -sSLo "/tmp/${GO_TARBALL}" "https://go.dev/dl/${GO_TARBALL}"
curl -sSLo "/tmp/${GO_TARBALL}.sha256" "${GO_SHA_URL}"
( cd /tmp && sha256sum -c "${GO_TARBALL}.sha256" )
rm -rf /usr/local/go
tar -C /usr/local -xzf "/tmp/${GO_TARBALL}"
rm -f "/tmp/${GO_TARBALL}" "/tmp/${GO_TARBALL}.sha256"
ln -sf /usr/local/go/bin/go /usr/local/bin/go

echo "==> building artad from artablok/arta-quantum@${ARTA_QUANTUM_REF}"
runuser -u artad -- bash -lc "
  set -euo pipefail
  export PATH=/usr/local/go/bin:\$PATH
  if [[ ! -d /home/artad/arta-quantum ]]; then
    git clone https://github.com/artablok/arta-quantum.git /home/artad/arta-quantum
  fi
  cd /home/artad/arta-quantum
  git fetch --all --tags
  git checkout ${ARTA_QUANTUM_REF}
  go build -o /home/artad/go/bin/artad ./cmd/artad
"

echo "==> initializing node home"
runuser -u artad -- /home/artad/go/bin/artad init "${MONIKER}" \
  --chain-id "${CHAIN_ID}" --home "${ARTAD_HOME}" >/dev/null

if [[ -n "${GENESIS_URL:-}" ]]; then
  echo "==> fetching genesis from ${GENESIS_URL}"
  curl -sSL "${GENESIS_URL}" -o "${ARTAD_HOME}/config/genesis.json"
  runuser -u artad -- /home/artad/go/bin/artad genesis validate \
    --home "${ARTAD_HOME}"
else
  echo "NOTE: GENESIS_URL empty — node initialized with a local genesis."
  echo "      Replace ${ARTAD_HOME}/config/genesis.json with the published"
  echo "      testnet genesis before starting (see deploy/README.md)."
fi

echo "==> applying operation settings"
sed -i "s|^minimum-gas-prices *=.*|minimum-gas-prices = \"${MIN_GAS_PRICES}\"|" \
  "${ARTAD_HOME}/config/app.toml"
sed -i "s|^laddr *= \"tcp://0.0.0.0:26657\"|laddr = \"${RPC_LADDR:-tcp://0.0.0.0:26657}\"|" \
  "${ARTAD_HOME}/config/config.toml"
if [[ -n "${PERSISTENT_PEERS:-}" ]]; then
  sed -i "s|^persistent_peers *=.*|persistent_peers = \"${PERSISTENT_PEERS}\"|" \
    "${ARTAD_HOME}/config/config.toml"
fi
if [[ -n "${SEEDS:-}" ]]; then
  sed -i "s|^seeds *=.*|seeds = \"${SEEDS}\"|" "${ARTAD_HOME}/config/config.toml"
fi

echo "==> installing systemd unit"
mkdir -p /etc/artad
cp "${ENV_FILE}" /etc/artad/node.env
chmod 600 /etc/artad/node.env
cp "${SCRIPT_DIR}/artad.service" /etc/systemd/system/artad.service
systemctl daemon-reload
systemctl enable artad

echo "==> done. Start with: systemctl start artad"
echo "    Validator key creation and gentx: see deploy/README.md."
