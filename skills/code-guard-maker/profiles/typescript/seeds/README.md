# TypeScript Seeds

Deliberate-violation fixtures for the TypeScript profile.
Every file in this directory is excluded from lint scope in the skill repo by path, and excluded from application lint scope in a target project by the exclusion patterns of its single-source guard data.
Copy one seed at a time into the matching source path class, run its command, record the result, revert the copy. Never commit a seed in application scope.
Surface tags: a seed whose surface is absent in the target guard-data (`surfaces.backend` / `surfaces.frontend` false) is not copied at all; its stage prints a SKIP line in `check-full` instead.

## Seed table

| Seed file | Surface | Expected rule | Command | Expected exit / finding signature |
| --- | --- | --- | --- |
| `stock-lint.seed.ts` | shared | `typescript/no-explicit-any` | `node scripts/tools/lint-edited-file.mjs` with stdin JSON naming the copied file, or `oxlint --max-warnings=0 <file>` | Exit 2 (edit loop) or 1 (direct oxlint); finding names `no-explicit-any` |
| `type-aware.seed.ts` | shared | `typescript/no-floating-promises` | `oxlint --type-aware --max-warnings=0 -c .oxlintrc.types.json --disable-nested-config <file>` | Non-zero exit; finding names `no-floating-promises` on the unhandled call line |
| `custom-rule.seed.ts` | shared | `SLOT_PLUGIN_NAME/SLOT_RULE_ID` (secret-equality shape) | `oxlint --max-warnings=0 <file>` | Non-zero exit; finding carries the rule fix hint text from the hints module |
| `boundary.seed.ts` | shared | `no-restricted-imports` | `oxlint --max-warnings=0 <file>` placed under a `SLOT_LAYER_GLOB` directory | Non-zero exit; finding names `no-restricted-imports` and the destination guidance |
| `size.seed.ts` | shared | Size metrics gate (`maxParams`, `maxDepth` keys in `guard-data.json`) | `node scripts/size/lint-metrics.mjs <file>` or the metrics stage of `check-fast` | Non-zero exit; report names the exceeded metric key and value |
| `suppression.seed.ts` | shared | `unicorn/no-abusive-eslint-disable` | `oxlint --max-warnings=0 <file>` | Non-zero exit; finding names the disable directive |
| `test-quality.seed.test.ts` | shared | Test-quality rule: test with no assertion | Test lint stage of `check-full` (`lint:tests` equivalent) | Non-zero exit; finding names the assertion rule and the test case name |
| `frontend-structure.seed.tsx` | frontend | `structure/ui-closed-consumers` (frontend script stage, PROFILE §7) | `node scripts/structure/check-frontend-structure.mjs --strict` with the seed copied outside the `uiClosed.allowedConsumerGlobs` classes and `SLOT_UI_CATALOG_PATH` bound to the guard-data ui catalog | Non-zero exit; finding prints `structure/ui-closed-consumers` on the catalog import line |
| `schema-naming.seed.prisma` | backend | `structure/<map-rule-id>` and `structure/<vocabulary-rule-id>` (schema script stage) | `node scripts/structure/check-schema-naming.mjs` with the seed copied to the guard-data `schemaNaming.schemaPath` location and its `zetaName` field word absent from the vocabulary file | Non-zero exit; findings name the map rule (wrong `@@map` value) and the vocabulary rule (unknown word `zeta`) |
| `stale-baseline.seed.json` | shared | Baseline staleness (any script stage baseline, PROFILE §7–§8) | Merge the seed entry into a stage baseline file, then run that stage in check mode (for example `node scripts/structure/check-backend-structure.mjs --strict`) | Non-zero exit; output reports the entry as stale (recorded count, current 0) and names the `--update-baseline` remedy |
| `test-cost-dom.seed.ts` | shared | `test-cost/unnecessary-dom-environment` (PROFILE §7/§11) | `node scripts/test-quality/check-test-cost.mjs` with the seed copied into a test root | Exit 1; finding names `test-cost/unnecessary-dom-environment` on line 1 and the node-environment fix |
| `tautology.seed.ts` | shared | `test-cost/tautological-expect` | `node scripts/test-quality/check-test-cost.mjs` with the seed copied into a test root | Exit 1; findings name `test-cost/tautological-expect` on both expect lines |
| `query-loop.seed.ts` | shared | `perf/query-in-loop` (PROFILE §7) | `node scripts/performance/check-query-patterns.mjs` with the seed copied into a source root (guard-data `performance.queryCallNames` containing `findUnique`) | Exit 1; finding names `perf/query-in-loop` on the in-loop `findUnique` line |
| `query-fingerprint.seed.json` | shared | `perf/query-fingerprint` (PROFILE §11) | `node scripts/test-quality/query-fingerprint.mjs --records <copy> --baseline scripts/baselines/performance/query-fingerprints.json` (empty baseline installed) | Exit 1; finding names the repeated legs fingerprint from caller `src/views/chairs.ts:9` with count 3; the single other-caller record stays unreported |
| `boundary.seed.ts` (resolved-graph pass) | shared | dependency-cruiser layer rule and `no-circular` (PROFILE §6) | `pnpm exec depcruise --config .dependency-cruiser.cjs <src roots>` with the seed copied under its `SLOT_LAYER_GLOB` layer path | Non-zero exit; violation names the `<layer>-downward-only` rule and the offending edge |
| Target-planted dummy credential (PROFILE §12; no fixture ships) | shared | gitleaks secret scanning | `gitleaks detect --redact --source .` on the temp copy with a dummy credential planted | Non-zero exit; finding names the planted line redacted; temp copy reversed after the run |

## Probe table

| Probe file | Surface | Pattern under test | Command | Expected result |
| --- | --- | --- | --- |
| `probe-import.seed.ts` | shared | Same-layer sibling import with a slot name | `oxlint --max-warnings=0 <file>` | Exit 0, no finding |
| `probe-test.seed.test.ts` | shared | Test case carrying an assertion | Test lint stage of `check-full` | Exit 0, no finding |
| `probe-secret-safe.seed.ts` | shared | Length check plus constant-time comparison | `oxlint --max-warnings=0 <file>` | Exit 0, no finding from the secret-equality rule |

## Recipe

1. Clean tree: run `check-fast` and `check-full` with no seed copied in. Both exit 0.
2. Per seed: copy, run, compare exit and signature, revert.
3. Per probe: copy, run, confirm exit 0, revert.
4. Post-edit hook: feed a sample stdin JSON record `{"tool_input":{"file_path":"<seed copy path>"}}` to `lint-edited-file`; confirm exit 2 and output at or under the configured line cap; repeat on a probe copy; confirm exit 0.
5. Timing: run `check-fast` and `check-full` timed on the clean tree (`/usr/bin/time -p node scripts/tools/check-fast.mjs` or the templates' stage-internal timers); record per-stage durations against the `speedBudgets` slots. Commit path over budget blocks sign-off until placement or scope changes.
