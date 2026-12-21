# Security Policy

Arta Blockchain LLC takes the security of Arta Quantum seriously. The project is
in development: there is no mainnet and no real funds at risk, but we treat
vulnerability reports with the same rigor as a production network.

## Reporting a vulnerability

**Do not open a public GitHub issue for security bugs.**

Instead, use [GitHub private vulnerability reporting](../../security/advisories/new)
for this repository. Include:

- affected component and commit/tag;
- a description of the issue and its impact;
- reproduction steps or a proof of concept;
- suggested mitigation, if any.

We aim to acknowledge reports within 5 business days.

## Scope

- `artad` node/CLI, chain application code, devnet tooling in this repository;
- CI workflows and repository configuration;
- post-quantum research code in `experimental/`.

Out of scope: third-party upstream vulnerabilities (report them to the upstream
project, e.g. Cosmos SDK / CometBFT, and tell us so we can track the fix);
theoretical attacks requiring a cryptographically relevant quantum computer
(see `docs/THREAT_MODEL.md` for our PQ planning).

## Safe harbor

Good-faith security research that follows this policy will not result in legal
action against the researcher.

## What never to share

- Validator or account private keys, seeds, mnemonics (devnet keys are
  disposable — generate new ones, do not transmit real ones);
- production configuration or credentials of any kind;
- unredacted logs containing secrets.
