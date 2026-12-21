# Contributing to Arta Quantum

Arta Quantum is developed by Arta Blockchain LLC. External contributions are
welcome via pull requests.

## Ground rules

- **No secrets, ever.** Never commit private keys, seeds, tokens or production
  configuration — including to private forks. Devnet keys are generated locally
  and are disposable.
- **Synthetic-only testing.** No real funds, no mainnet/public-testnet signing.
- **Honest claims.** No invented benchmarks, audits, partnerships or user
  numbers. No "quantum-proof" or guaranteed-security claims.
- Standard modules only: custom modules require an ADR and a documented reason.

## Branch and PR workflow

1. Branch from `main`: `docs/…`, `feat/…`, `fix/…`, `test/…`, `research/…`,
   `chore/…`.
2. Keep PRs focused; inspect your own complete diff before requesting review.
3. All CI checks must pass before merge. Merges are squash merges; delete the
   branch after merge.
4. Update `docs/STATUS.md` when a milestone changes state.

## Local checks (run before pushing)

```bash
gofmt -l .            # must print nothing
go vet ./...
go test ./...
go build ./...
```

Heavy tests, fuzzing and PQ benchmarks run manually via workflow dispatch —
do not enable them in per-push CI (see `docs/CI_POLICY.md`).

## Review expectations

- Correctness and minimalism over cleverness.
- Every architectural decision lands in `docs/adr/`.
- Documentation updated in the same PR as the code it describes.

## Security issues

Do not open public issues. See [SECURITY.md](SECURITY.md).
