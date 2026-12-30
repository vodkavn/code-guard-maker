# Go Seeds

Deliberate-violation fixtures for the Go profile.
Every file in this directory is excluded from lint scope in the skill repo by path, and excluded from application lint scope in a target project by path exclusion (the `testdata` exclusion shape for analyzer fixtures, plus the seed directory exclusion in the target single-source data).
Copy one seed at a time into the matching package class, run its command, record the result, revert the copy. Never commit a seed in application scope.

## Seed table

| Seed file | Surface | Expected rule | Command | Expected exit / finding signature |
| --- | --- | --- | --- |
| `stock-lint.seed.go` | backend | `errcheck` (discarded error) | `make check-fast` with the seed copied into a normal package, or the package-scoped stock lint from PROFILE §10 | Non-zero exit; finding names `errcheck` on the discarded error line |
| `typegate.seed.go` | backend | `govet` printf check | Stock lint stage (`golangci-lint run` / `go vet ./...`) | Non-zero exit; `go vet` printf finding on the format call line |
| `custom-analyzer.seed.go` | backend | `SLOT_ANALYZER_NAME` (secret-compare shape) | Analyzer stage (`make lint-erp` equivalent, `go vet -vettool` over the package) | Non-zero exit; report carries the analyzer name and the constant-time fix sentence |
| `boundary.seed.go` | backend | `depguard` layer rule for `SLOT_LAYER_PACKAGE_GLOB` files | Stock lint stage with the seed copied under a service-class package path | Non-zero exit; finding names `depguard` transport-free style rule and the package |
| `size.seed.go` | backend | `revive` `argument-limit` and `max-control-nesting` | Stock lint stage | Non-zero exit; findings name both revive rules with the configured limits |
| `suppression.seed.go` | backend | `nodirective` analyzer; `nolintlint` as backstop | Analyzer stage, then stock lint stage | Analyzer report names the directive comment; stock run names `nolintlint` on the same line |
| `test-quality.seed_test.go` | backend | `testbody` analyzer shape (test with no assertion) | Analyzer stage over the copied test package | Non-zero exit; report names the test-body rule and the test function |
| `testsize.seed_test.go` | backend | `testsize` analyzer (assertions over the unit ceiling) | Analyzer stage over the copied test package with the template ceilings installed | Non-zero exit; report names `testsize`, the test function, its assertion count, and the ceiling |
| `query-loop.seed.go` | backend | `queryloop` gate (PROFILE §7) | `repogate queryloop` with the seed copied into a normal package and `FindByID` listed in layout `performance.queryCallNames` | Exit 1; finding prints `queryloop` gate line on the in-loop `FindByID` call with the batching fix |
| `query-fingerprint.seed_test.go` | backend | `perf/query-fingerprint` detection fixture (PROFILE §11; passes when detection works) | Copy into the `queryfingerprint` helper package and run its tests (`go test ./testsupport/queryfingerprint/...`) | Test passes by asserting exactly one count-3 finding for the repeated legs fingerprint; the single other-caller record stays unreported |
| `schema-naming.seed.prisma` | backend | `names` gate schema-naming checks (map name + vocabulary) | `repogate names` with the seed copied to the layout `schemaNaming.schemaPath` location, its `zetaName` word absent from the vocabulary file | Exit 1; findings print `names` gate lines naming the wrong `@@map` value and unknown word `zeta` |
| `contract-inventory.seed.json` | backend | Contract-test route inventory gate (PROFILE §11) | `go test` run of the copied contract test with this inventory merged in | Test failure; report names the declared route as not registered or missing its declared guards |
| Target-planted dummy credential (PROFILE §12; no fixture ships) | backend | gitleaks secret scanning | `make secrets` on the temp copy with a dummy credential assignment planted | Non-zero exit; finding names the planted line redacted; temp copy reversed after the run |

## Probe table

| Probe file | Surface | Pattern under test | Command | Expected result |
| --- | --- | --- | --- |
| `probe-secret-safe.seed.go` | backend | Constant-time secret comparison | Analyzer stage | Exit 0, no finding from the secret-compare analyzer |
| `probe-test.seed_test.go` | backend | Test carrying a failing assertion | Analyzer stage over the test package | Exit 0, no test-body finding |

## Recipe

1. Clean tree: run `check-fast` and `check-full` with no seed copied in. Both exit 0.
2. Per seed: copy, run, compare exit and signature, revert.
3. Per probe: copy, run, confirm exit 0, revert.
4. Post-edit hook: feed a sample stdin JSON record `{"tool_input":{"file_path":"<seed copy path>"}}` to `lint-edited-file`; confirm exit 2 and output at or under the configured line cap; repeat on a probe copy; confirm exit 0.
5. Planted-fault pass: run the fault-plan shape from PROFILE §11 over the target fault list; every fault must be caught, mirroring the three-exit contract (0 all caught, 1 a fault passed, 2 nothing judged).
6. Timing: run `make check-fast` and `make check-full` timed on the clean tree (`/usr/bin/time -p make check-fast`); record durations against the layout `speedBudgets` slots. Commit path over budget blocks sign-off until placement or scope changes.
