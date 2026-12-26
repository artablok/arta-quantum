# Arta Wallet integration specification (test-only)

**Owner:** Arta Blockchain LLC · Milestone 4 · 2026-12-21
**Status:** specification for test integration against the disposable devnet.
**Scope guard:** this document describes *test-only* integration. It does not
enable mainnet signing, uses no real wallet credentials, and contains **no
migration path from any prior system**. Devnet chain ID `arta-quantum-devnet-1`
is ephemeral; every value below must be revalidated against any future network
before reuse.

**Public network:** `arta-quantum-1` has produced blocks since 23 December 2026.
It is a different chain and is **not covered by this specification**: chain ID,
endpoints, fees and account data below are devnet values and have not been
validated against it. The browser wallet that connects to `arta-quantum-1` is
maintained separately in
[`artablok/arta-wallet`](https://github.com/artablok/arta-wallet). Public RPC
access to that network is not confirmed.

---

## 1. Chain identity and metadata

| Field | Value (devnet) | Notes |
|-------|----------------|-------|
| Chain ID | `arta-quantum-devnet-1` | wallet MUST pin exactly this string for devnet |
| Bech32 account prefix | `arta` (e.g. `arta1…`) | set by the node at startup (`app.SetBech32Config`) |
| Validator operator prefix | `artavaloper` | |
| Consensus address prefix | `artavaloper`/`artavalcons` for node/consensus identities | |
| Key type (devnet) | secp256k1 (ECDSA) | standard Cosmos SDK account key; PQ account keys are research-only (see `docs/research/pq-strategies.md`) |
| Consensus | CometBFT BFT, single-block finality | typical devnet block time measured ~1.4 s (2026-12-21) |
| Binary / RPC daemon | `artad` (Cosmos SDK v0.55.2) | |

Recommended chain-registry-style record (devnet):

```json
{
  "chain_id": "arta-quantum-devnet-1",
  "bech32_prefix": "arta",
  "denom": {
    "base": "art",
    "display": "ART",
    "decimals": 6
  },
  "apis": {
    "rpc": ["http://127.0.0.1:26657"],
    "rest": ["http://127.0.0.1:1317"],
    "grpc": ["127.0.0.1:9090"]
  }
}
```

Decimals `6` is an **assumption for the devnet only**; final decimals,
supply and economics are undecided (owner-gated). The wallet must read
decimals from chain metadata, never hard-code them.

## 2. Denominations

- Base denom: `art` (smallest unit).
- Display denom: `ART` (placeholder, undecided).
- Conversion: 1 ART = 10^6 art (devnet assumption).
- Fees: paid in `art`. Devnet smoke fee for a simple transfer: `5,000 art`
  (gas 87,548; gas price ≈ 0.057 art/gas). Treat as a measurement, not a
  committed fee schedule.
- The wallet must display fees before signing and refuse to sign when the
  fee denom is not `art` on this chain.

## 3. Account, transaction and signing flow

1. **Account creation.** Generate secp256k1 key; store locally (device
   keystore). Address = Bech32(pubkey_hash, prefix `arta`).
2. **Account query.** `GET /cosmos/auth/v1beta1/accounts/{address}` (REST) or
   gRPC `cosmos.auth.v1beta1.Query/Account`; requires `account_number` and
   `sequence` for signing.
3. **Balance query.** `GET /cosmos/bank/v1beta1/balances/{address}`.
4. **Fee estimation.** `POST /cosmos/tx/v1beta1/simulate` with the unsigned tx,
   or `artad tx … --gas auto` logic client-side. Apply a safety multiplier
   (≥1.3) — matching the node CLI default.
5. **Sign.** `SIGN_MODE_DIRECT`: the wallet marshals a `cosmos.tx.v1beta1.SignDoc`
   whose fields are `body_bytes`, `auth_info_bytes`, **`chain_id`** and
   **`account_number`** — chain ID and account number live on the SignDoc,
   *not* in `AuthInfo`. (The account `sequence` is in
   `AuthInfo.signer_infos`.) **Never sign without the user seeing chain ID,
   fee, and the decoded message list.**
6. **Broadcast.** `POST /cosmos/tx/v1beta1/txs` (REST) or CometBFT RPC
   `broadcast_tx_sync`; then poll `GET /cosmos/tx/v1beta1/txs/{hash}` until
   included.
7. **Finality.** With BFT single-block finality, inclusion + one subsequent
   block (prevents short reorgs in dev tooling) is sufficient for devnet UX;
   production policy undecided.

Reference transfer message (synthetic example):

```json
{
  "@type": "/cosmos.bank.v1beta1.MsgSend",
  "from_address": "arta1czqp33lq46ccd64vazaqm8ved6qql3ldjhy7n7",
  "to_address": "arta1…receiver…",
  "amount": [{"denom": "art", "amount": "1000000"}]
}
```

## 4. Minimum API requirements

| Capability | Endpoint (REST gateway) | CometBFT RPC fallback |
|------------|--------------------------|------------------------|
| Node status / height | `GET /cosmos/base/tendermint/v1beta1/node_info` | `GET /status` |
| Block by height | `GET /cosmos/base/tendermint/v1beta1/blocks/{height}` | `GET /block?height={h}` |
| Latest block time | `GET /blocks/latest` | `GET /status` |
| Account (number/sequence) | `GET /cosmos/auth/v1beta1/accounts/{addr}` | — |
| Balances | `GET /cosmos/bank/v1beta1/balances/{addr}` | — |
| Simulate fee | `POST /cosmos/tx/v1beta1/simulate` | — |
| Broadcast | `POST /cosmos/tx/v1beta1/txs` | `broadcast_tx_sync` |
| Tx by hash | `GET /cosmos/tx/v1beta1/txs/{hash}` | `tx_search` |
| Staking (validators, delegations) | `GET /cosmos/staking/v1beta1/validators`, `…/delegations/{delegator}` | — |
| Governance | `GET /cosmos/gov/v1/proposals` | — |

REST endpoints require the node's API server (`app.toml: api.enable = true`,
devnet default off — enable in the devnet harness if the wallet tests REST;
gRPC/RPC are always available).

## 5. Synthetic test vectors

All values below are synthetic (generated by the disposable devnet on
2026-12-21, keys destroyed on teardown). They are shape-stable examples for
unit tests, not real funds.

- Account address: `arta1czqp33lq46ccd64vazaqm8ved6qql3ldjhy7n7`
- Validator operator: `artavaloper1czqp33lq46ccd64vazaqm8ved6qql3ldxxlpsk`
- Transfer (1,000,000 art) included at height 14, fee 5,000 art, gas 87,548.
- Delegation (50,000,000 art) → shares `150000000.000000000000000000`.
- Governance: proposal #1 with deposit 10,000,000 art → `PROPOSAL_STATUS_VOTING_PERIOD`.
- PQ fixed-seed round-trip tests and FIPS 204 size checks for future key
  types: `experimental/pq/roundtrip_test.go` (not external KAT vectors;
  conformance is not claimed).

### 5.1 Full SIGN_MODE_DIRECT SignDoc fixture

Exact SignDoc for a synthetic 1,000,000 art transfer (fee 5,000 art,
gas 87,548, memo `arta wallet sign fixture`, account_number 7 on chain
`arta-quantum-devnet-1`; receiver is the fixed 20-byte address
`sdk.AccAddress(bytes.Repeat([]byte{0x42}, 20))`). `chain_id` and
`account_number` are fields of the SignDoc; the sequence would sit in
`AuthInfo.signer_infos`. Reproduce with `go test ./app -run
TestSignDocFixture -v` (regenerates a fresh synthetic sender key each run;
receiver, amounts and structure are stable).

```json
{
  "account_number": "7",
  "auth_info_bytes": "Ck4KRgofL2Nvc21vcy5jcnlwdG8uc2VjcDI1NmsxLlB1YktleRIjCiECTlWxWjg/iIZMrdX7Y8EhGIzLbtKdPvYsUv6Rcp46TPwSBAoCCAESEQoLCgNhcnQSBDUwMDAQ/KsF",
  "body_bytes": "CooBChwvY29zbW9zLmJhbmsudjFiZXRhMS5Nc2dTZW5kEmoKK2FydGExOHluZm43bW0wbWt0OWE1ZTVuMjNmejl1N2pkZ2ZnOTU1bGY0MzASK2FydGExZ2ZweXlzanpnZnB5eXNqemdmcHl5c2p6Z2ZweXlzanozbWV2d24aDgoDYXJ0EgcxMDAwMDAwEhhhcnRhIHdhbGxldCBzaWduIGZpeHR1cmU=",
  "chain_id": "arta-quantum-devnet-1",
  "sign_doc_note": "chain_id and account_number are SignDoc fields; sequence lives in AuthInfo.signer_infos",
  "sign_mode": "SIGN_MODE_DIRECT",
  "synthetic_from": "arta18ynfn7mm0mkt9a5e5n23fz9u7jdgfg955lf430",
  "synthetic_warning": "generated with disposable synthetic keys; never use on any live network"
}
```

Wallet unit tests MUST mark these as synthetic fixtures and never reuse them
against any live network.

## 6. Chain-ID validation and error handling

- The wallet binds every signature to an exact chain ID. On any mismatch
  between configured and node-reported chain ID (`/status.node_info.network`),
  **refuse to sign and refuse to broadcast**; show "Wrong network" with both
  IDs.
- `account sequence mismatch` → refresh account query, re-sign with the new
  sequence, ask the user to confirm again.
- `insufficient funds` → re-query balance, show the shortfall in ART display
  units.
- Fee-denom mismatch (not `art`) → hard stop (possible misconfigured node or
  phishing endpoint).
- Node unreachable / timeout → retry with backoff; never fall back to a
  different endpoint with a different chain ID silently.
- Simulation failure → decode and show the message-level error before allowing
  the user to retry.

## 7. Modular boundary for future networks

The wallet should isolate chain specifics behind a network adapter so Arta
Quantum devnet support does not entangle other (future) networks:

```text
NetworkAdapter (interface)
├─ metadata(): ChainID, Bech32Prefixes, Denoms, KeyType, API endpoints
├─ validateAddress(addr): ok / error reason
├─ accountState(addr): { accountNumber, sequence, balances }
├─ buildTransfer(src, dst, amount, memo): unsigned TxPayload
├─ estimateFee(unsignedTx): FeeQuote (display units + base units)
├─ sign(payload, keyHandle, chainID): raw tx bytes   // keyHandle never leaves secure storage
├─ broadcast(rawTx): { hash, accepted }
└─ confirmed(hash): { included, height, success, log }

ArtaQuantumDevnetAdapter implements NetworkAdapter   // this document
```

Rules: signing logic never branches on chain ID inside the adapter; a new
network is a new adapter + metadata record + test vectors. PQ key support, when
it graduates from research, arrives as a new `KeyType` in metadata plus new
adapters' test vectors — not as changes to the generic flow.

## 8. Security and scam-prevention notes

- Show destination address in full plus a contact label; warn on first-time
  destinations and on address changes after past interactions.
- Warn on memo fields resembling credentials (users are tricked into pasting
  secrets).
- Always simulate; present decoded messages (not raw JSON) for confirmation.
- These are wallet-side mitigations; the chain provides deterministic
  simulation and finality to support them (see `docs/THREAT_MODEL.md`).
