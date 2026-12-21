# CI cost policy

**Owner:** Arta Blockchain LLC — applies to all GitHub Actions usage in this repository.

GitHub Actions minutes are treated as a scarce resource. Every workflow MUST follow
these rules (derived from the build assignment, revision 2):

1. **Triggers:** CI runs on `pull_request` and on pushes to the default branch
   (`main`) only. Never on arbitrary branch pushes.
2. **Concurrency:** every workflow defines a `concurrency` group with
   `cancel-in-progress: true` so superseded runs are cancelled.
3. **Path filters:** documentation-only changes skip build/test jobs via
   `paths-ignore`.
4. **One fast lane:** a single Linux job performs format check, lint (vet),
   unit tests and the basic build. No duplicate test execution across jobs.
5. **Timeouts:** every job has a timeout (10–15 minutes for fast checks).
6. **Runners:** smallest practical runner (`ubuntu-latest`). No Windows/macOS
   matrices for routine PRs.
7. **Heavy jobs:** multi-validator soak tests, fuzzing, sanitizers, release
   matrices and PQ benchmarks run **only** via `workflow_dispatch` (manual) —
   never per push/PR.
8. **Third-party actions:** pinned by commit SHA; minimal set; permissions
   reviewed. Default token permission is `contents: read`.
9. **No `pull_request_target`** execution of untrusted code.
10. **Caching:** Go module/build caches enabled; never cache secrets.
11. **No scheduled jobs** to keep the repo "looking active".

## Current workflows

| Workflow | Trigger | Jobs | Timeout |
|----------|---------|------|---------|
| `ci.yml` | PR + push to `main` (docs paths ignored) | `build-test` (fmt, vet, unit tests, build) | 15 min |
| `pq-benchmarks.yml` | `workflow_dispatch` only | `pq-bench` (experimental PQ benchmarks, Linux) | 15 min |
| `devnet-smoke.yml` | `workflow_dispatch` only | `devnet-smoke` (3-validator disposable devnet + smoke tests) | 15 min |

## Review checklist (before merging any CI change)

- [ ] Triggers limited to PR + default branch (plus explicit `workflow_dispatch` for heavy jobs)
- [ ] `concurrency` + `cancel-in-progress: true` present
- [ ] No duplicate test executions
- [ ] Job timeouts set (10–15 min)
- [ ] `permissions: contents: read` (or tighter) at workflow level
- [ ] Third-party actions pinned by SHA
- [ ] Heavy/manual jobs only on dispatch
