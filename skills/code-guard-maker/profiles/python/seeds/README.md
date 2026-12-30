# Python Seeds

Deliberate-violation fixtures for the Python profile.
Every file in this directory is excluded from lint scope in the skill repo by path, and excluded from application lint scope in a target project by the `exclude` patterns in its boundaries data.
Copy one seed at a time into the matching path class, run its command, record the result, revert the copy. Never commit a seed in application scope.

Outcome basis: rule codes marked stock come from the Context7-verified selection in PROFILE.md §2 (`F401` unused import, `F841` unused variable, `RUF100` unused suppression, `C901`/`PLR0912`/`PLR0915` complexity settings), plus the 0.3.0 batch additions verified against current docs in PROFILE.md §2 (Ruff `S602`, Bandit `B602`). Outcomes must be re-confirmed in the target project during its own §12 verification, using the planted-seed script on a temp copy (PROFILE.md §11) with the clean tree green. A mismatch is a profile defect to report.

## Seed table

| Seed file | Expected rule | Command | Expected exit / finding signature |
| --- | --- | --- | --- |
| `stock-lint.seed.py` | `F401` (unused import) and `F841` (unused local) | `python3 scripts/check-fast.py` with the seed copied into a source root, or `ruff check <file>` | Non-zero exit; findings name `F401` on the import line and `F841` on the local assignment |
| `format.seed.py` | Formatter gate (`ruff format`) | `ruff format --check <file>` (flag spelling verified, PROFILE.md §2) | Exit 1; output names the file as would-reformat |
| `type.seed.py` | mypy incompatible return | `mypy <file>` scoped outside any legacy module override | Non-zero exit; error text reports an incompatible return value type |
| `boundary.seed.py` | import-linter `layers` contract | `lint-imports` with the seed copied so its import crosses from a higher layer package into `SLOT_LOW_LAYER` in the forbidden direction | Non-zero exit; broken-contract report names the layers contract and the import chain |
| `custom-print.seed.py` | `guard/no-print-in-service` | `guardcheck` stage with the seed copied under a `SLOT_SERVICE_GLOB` path | Exit 1; finding prints `guard/no-print-in-service` with the logging fix text |
| `custom-secret.seed.py` | `guard/no-secret-equality` | `guardcheck` stage on the copied file | Exit 1; finding prints `guard/no-secret-equality` with the constant-time fix text |
| `custom-swallowed.seed.py` | `guard/no-swallowed-except` | `guardcheck` stage on the copied file | Exit 1; finding prints `guard/no-swallowed-except` on the handler line |
| `size.seed.py` | `C901` (max-complexity) and `PLR0912` (max-branches) | `ruff check <file>` with the target complexity settings from `pyproject.toml` | Non-zero exit; findings name `C901` and `PLR0912` with the configured limits |
| `suppression.seed.py` | `guard/no-suppression-comment` (rung 3); `RUF100` covers the unused-directive variant at stock level | `guardcheck` stage on the copied file | Exit 1; finding prints `guard/no-suppression-comment` on the directive line |
| `test-quality.seed.py` | `guard/test-no-assertion` (target-authored rung-3 rule following the skeleton pattern; not in the template skeleton) | `guardcheck` stage over the copied test file | Exit 1 once the target rule is authored per PROFILE.md §5; before that authoring step the seed documents the gap and the §12 run records it as open |
| `tautology.seed.py` | `guard/test-tautology` (constant assert and self-compare) | `guardcheck` stage on the copied file | Exit 1; findings name `guard/test-tautology` on both assertion lines |
| `query-loop.seed.py` | `guard/no-query-in-loop` | `guardcheck` stage on the copied file | Exit 1; finding names `guard/no-query-in-loop` on the in-loop `session.query(...)` line |
| `query-fingerprint.seed.json` | `perf/query-fingerprint` (PROFILE §11) | `python3 scripts/test-quality/query_fingerprint.py --records <copy> --baseline scripts/guard-data/query-fingerprints.json` (empty baseline installed) | Exit 1; finding names the repeated legs fingerprint from caller `app/views/chairs.py:9` with count 3; the single other-caller record stays unreported |
| `sast.seed.py` | Bandit `B602` (subprocess with `shell=True`) and Ruff `S602` | Bandit stage in `check-full`, or `bandit <file>` / `ruff check <file>` | Non-zero exit; findings name `B602`/`S602` on the `shell=True` line |
| `duplication-a.seed.py` + `duplication-b.seed.py` (pair, copy both) | Clone detection by the selected stock tool (jscpd threshold or pylint `R0801`), or the rung-2 fallback script | Duplication stage in `check-full` with the pair copied into the source root | Non-zero exit; report names the cloned block spanning both files |
| Target-planted dummy credential (PROFILE.md §12; no fixture ships) | gitleaks secret scanning | `gitleaks detect` stage on the §11 temp copy with a dummy credential assignment planted | Non-zero exit; finding names the planted line redacted; temp copy deleted after the run |

## Probe table

| Probe file | Pattern under test | Command | Expected result |
| --- | --- | --- | --- |
| `probe-import.seed.py` | Import in the allowed downward direction for the target layer order | `lint-imports` | Exit 0, no broken contract |
| `probe-secret-safe.seed.py` | Constant-time comparison via `hmac.compare_digest` | `guardcheck` stage | Exit 0, no `guard/no-secret-equality` finding |
| `probe-test.seed.py` | Test case carrying an assertion | `guardcheck` stage with the target test rule authored | Exit 0, no test-body finding |

## Recipe

1. Clean tree: run `check-fast` and `check-full` with no seed copied in. Both exit 0.
2. Per seed: copy, run, compare exit and signature, revert.
3. Per probe: copy, run, confirm exit 0, revert.
4. Post-edit hook: feed a sample stdin JSON record `{"tool_input":{"file_path":"<seed copy path>"}}` to `lint-edited-file.py`; confirm exit 2 and output at or under the configured line cap; repeat on a probe copy; confirm exit 0.
5. Planted-seed script: run the §11 temp-copy script over the full table; every seed row must print caught before the profile counts as verified in the target.
