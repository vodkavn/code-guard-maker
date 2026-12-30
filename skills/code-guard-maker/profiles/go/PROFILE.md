# Go Profile

Executable guidance for a Go guard-lint system built on golangci-lint plus local `go/analysis` analyzers.
Evidence repo: `product-backend/` (Go) for every mechanism shape in this profile. Paths in §2 name the files read on 2026-12-30.
Target-side entrypoint names are fixed by contract: `lint-edited-file`, `check-fast`, `check-full`. §10 maps each name to its evidence-repo command.

## 1. Detection

Signals, checked in the target tree root:

| Signal | Witness |
| --- | --- |
| `go.mod` exists | A Go module file declaring the module path |
| `.golangci.yml` exists | A golangci-lint v2 config with `version: "2"` and `linters.default: none` |
| `tools/layout.json` exists (optional, strong signal) | The single-source layout data file read by analyzers and whole-repo gates |

### Scope: backend-only

This profile is backend-only by scope. Go targets serve the backend surface; the shared/backend/frontend surface grid lives in the TypeScript profile. A frontend need in a Go project routes to the TypeScript profile frontend surface (or a future frontend profile), never to invented frontend rules in this profile. Every template, rule, and seed in this profile carries surface `backend` (§3, §12).

Rules:

- `go.mod` alone selects this profile for a starting tree. A present `.golangci.yml` confirms the stock selection posture in §4.
- A monorepo selects this profile once per Go module. Each module carries its own `layout.json` data file or one shared file named in §6.
- Priority: a tree matching this profile and another language profile is a multi-language target. One profile per language module.

## 2. Canonical toolchain

| Role | Tool | Pin method | Check command | Fix command |
| --- | --- | --- | --- | --- |
| Formatter | gofumpt (via golangci-lint formatters) | golangci-lint pinned in a separate tools module | `golangci-lint fmt --diff` | `golangci-lint fmt <paths>` on owned files |
| Import order | gci (via golangci-lint formatters) | Same pin; sections in `.golangci.yml` | Same formatter check | Same formatter fix |
| Stock linter | golangci-lint v2 | Separate module file with its own sum file; binary built under `build/bin` with a hash-derived name | `golangci-lint config verify` then `golangci-lint run --allow-serial-runners ./...` | Manual fix per finding |
| Type/vet gate | `go vet` (govet inside golangci-lint) plus compiler | Go toolchain version pinned by the target `go.mod` toolchain line | Inside the stock linter run; compiler refusal at build | Manual fix per finding |
| Custom rules | `go/analysis` analyzers in one multichecker binary, run via `go vet -vettool` | Local module sources; golang.org/x/tools version pinned in the tools module | `<runner> erplint ./...` in the full gate (§10) | Each analyzer message names the fix |
| Whole-repo gates | One local gate binary with named subcommands | Local module sources | `<runner> repogate all` in the full gate (§10) | Each finding prints wrong and fix (§7) |
| Guard tests | `go test` with `analysistest` for analyzers | Same module pins | `go test ./tools/<analyzer-tool>/...` | Manual fix per finding |

Docs-verify log:

| Choice | Source consulted | Date |
| --- | --- | --- |
| golangci-lint v2 config shape: `version`, `run`, `issues`, `formatters`, `linters.default: none`, explicit enable list, per-linter settings | `product-backend/.golangci.yml` | 2026-12-30 |
| gofumpt and gci formatter settings | `product-backend/.golangci.yml` `formatters` block | 2026-12-30 |
| forbidigo and depguard as config-declared forbidden patterns | `product-backend/.golangci.yml` `forbidigo` / `depguard` settings; header comment naming the split with `tools/layout.json` | 2026-12-30 |
| Central analyzer registration and `go vet -vettool` execution | `product-backend/tools/erplint/main.go` | 2026-12-30 |
| Analyzer test shape with `analysistest.Run` over `testdata/<rule>` | `product-backend/tools/erplint/erplint_test.go` | 2026-12-30 |
| Single-source layout data read by analyzers | `product-backend/tools/erplint/layout.go`, `product-backend/tools/layout.json` | 2026-12-30 |
| Makefile entrypoints `lint`, `lint-erp`, `lint-repo`, `check`, `check-fast`, `list-exemptions`, `pkgsize-update`, `plant` | `product-backend/Makefile` | 2026-12-30 |
| Fast and full git hooks; edit-loop script with stdin JSON, exit 2, line cap | `product-backend/.githooks/pre-commit`, `product-backend/.githooks/pre-push`, `product-backend/scripts/lint-edited-file.sh` | 2026-12-30 |
| Generated-drift gate by regeneration to a temp tree plus diff and untracked check | `product-backend/Makefile` `gen-drift` target, `product-backend/scripts/gen-drift.sh` | 2026-12-30 |
| Tools pinned in separate module files; hash-named binaries under `build/bin` | `product-backend/tools/*.mod`, `product-backend/scripts/lint-tool.sh` | 2026-12-30 |
| Coverage floors file and checker | `product-backend/tools/coverage-floors.json`, `product-backend/tools/covfloor/` | 2026-12-30 |
| Whole-repo finding format `path:line: gate: wrong: fix` | `product-backend/tools/repogate/main.go` header | 2026-12-30 |

Explicit statement: toolchain claims in this profile rest on the workspace files in the table above, read on 2026-12-30. No external documentation lookup was performed for this profile batch. A target project re-verifies versions against current tool documentation at adoption time and records the result in its own inventory doc (§15).

## 3. Config templates

Install rule for every row: copy the template into the target project, strip the `.tmpl` suffix, replace every `SLOT_` value. A template with a live config name never sits inside this skill repo.

| Template file | Target path | Slot values |
| --- | --- | --- |
| `templates/.golangci.yml.tmpl` | `.golangci.yml` | `SLOT_MODULE_PATH`, `SLOT_BUILD_TAG`, `SLOT_GOCYCLO_MIN`, `SLOT_DUPL_THRESHOLD`, `SLOT_FILE_MAX`, `SLOT_ARG_LIMIT`, `SLOT_NESTING_LIMIT`, `SLOT_FORBIDDEN_CALL`, `SLOT_FORBIDDEN_MESSAGE`, `SLOT_BANNED_PACKAGE`, `SLOT_BANNED_DESC`, `SLOT_LAYER_PACKAGE_GLOB` |
| `templates/layout.json.tmpl` | `tools/layout.json` | `SLOT_GO_MODULE`, `SLOT_LAYER_ID`, `SLOT_LAYER_PATH`, `SLOT_ALLOWED_LAYER_ID`, `SLOT_PACKAGE_PATH`, `SLOT_MAX_FILES`, `SLOT_MAX_LINES`, `SLOT_MAX_TEST_FILES`, `SLOT_GENERATED_DIR`, `SLOT_CLOCK_PACKAGE` |
| `templates/coverage-floors.json.tmpl` | `tools/coverage-floors.json` | `SLOT_PACKAGE_PATH`, `SLOT_DEFAULT_FLOOR`, `SLOT_PACKAGE_FLOOR` |
| `templates/tools/golangci-lint.mod.tmpl` | `tools/golangci-lint.mod` | `SLOT_GOLANGCI_VERSION` |
| `templates/scripts/lint-tool.sh.tmpl` | `scripts/lint-tool.sh` | Hash-named binary runner skeleton (§10) |
| `templates/scripts/lint-edited-file.sh.tmpl` | `scripts/lint-edited-file.sh` | `SLOT_MAX_OUTPUT_LINES` |
| `templates/scripts/gen-drift.sh.tmpl` | `scripts/gen-drift.sh` | `SLOT_GENERATED_DIR`, `SLOT_GENERATE_COMMAND` |
| `templates/erplint/main.go.tmpl` | `tools/erplint/main.go` | `SLOT_ANALYZER_NAME` registration (rung 3, last resort) |
| `templates/erplint/example-analyzer.go.tmpl` | `tools/erplint/<analyzer>.go` | Secret-compare shaped example analyzer (rung 3) |
| `templates/erplint/example-analyzer_test.go.tmpl` | `tools/erplint/<analyzer>_test.go` | `analysistest` skeleton (rung 3) |
| `templates/repogate/main.go.tmpl` | `tools/repogate/main.go` | Whole-repo gate skeleton with finding format (rung 2) |
| `templates/Makefile.tmpl` | `Makefile` | Target wiring for §10 entrypoints |
| `templates/hooks/pre-commit.tmpl` | `.githooks/pre-commit` | Calls `check-fast` |
| `templates/hooks/pre-push.tmpl` | `.githooks/pre-push` | Calls `check-full` |
| `templates/ci/github-check.yml.tmpl` | OPTIONAL `.github/workflows/check.yml` | Calls `check-full`; installs only when the owner selects GitHub |
| `templates/ci/gitlab-check.yml.tmpl` | OPTIONAL `.gitlab-ci.yml` | Calls `check-full`; installs only when the owner selects GitLab |

Placeholder rule: every `SLOT_` string in a template binds to a §13 slot or a §3 value source. Template order follows the §4 ladder: `.golangci.yml` (rung 1) first, whole-repo gate and data templates (rung 2) next, `erplint/` templates (rung 3) last with a LAST RESORT header.

## 4. Stock rule selection

Decision ladder (stock-first) — build on stock tooling first. A rule enters at the lowest rung that can express it. Move up a rung only when the rung below demonstrably cannot express the rule; the profile author records the failed rung test per rule in the inventory (§15).

| Rung | Mechanism | Use when |
| --- | --- | --- |
| 1. Stock + declarative config | golangci-lint stock linters with `default: none`; config-declared forbidden patterns (`forbidigo` call patterns, `depguard` package rules) | The check is per-package and decidable by a stock linter or a config pattern list |
| 2. Whole-repo/consistency script | A gate binary reading `tools/layout.json` for facts no single package exhibits | The check needs whole-tree facts: file naming, table ownership, duplicated helpers, unused exports, package size, generated drift |
| 3. Custom AST rule (last resort) | A `go/analysis` analyzer in the central multichecker (§5) | A named gap remains after rungs 1–2: typed AST shape (operand types, call arguments, test-body structure) config patterns cannot decide |

Rung test per rule: state the rule in one sentence, attempt rung 1 expression, record the exact missing capability when rung 1 fails, attempt rung 2, record the exact missing capability when rung 2 fails. Only then open rung 3. Standing example of the split: banned calls and banned packages live in config (rung 1); layer rules that need typed import facts across packages live in analyzers with a recorded reason (rung 3); file-name and ownership facts live in the whole-repo gate (rung 2).

Selection method:

1. Start from `linters.default: none`. Enable linters one row at a time with a reason. Evidence posture: `product-backend/.golangci.yml` (read 2026-12-30) enables an explicit list grouped by purpose (correctness, errors and nil, context/HTTP/SQL, security, architecture, size and duplication, logging, style, tests).
2. Record per-linter settings in the same config file. Reference §8 thresholds by layout data keys where a checker reads them; settings that only a stock linter reads stay in `.golangci.yml` with the number recorded once, in config, never repeated in prose.
3. `config verify` runs before the linter in the `lint` target, so a malformed config fails fast.

Representative core set in the template (adopt by decision, row by row): `govet` (enable-all with recorded disables), `staticcheck`, `errcheck` (type assertions and blank assignments checked), `gosec`, `revive` (argument-limit, max-control-nesting, file-length-limit, filename-format rows), `gocyclo`, `dupl`, `gocritic`, `modernize`, `nolintlint` (explanations and specific linters required), test linters (`thelper`, `tparallel`, `usetesting`). Example starting points seen in evidence repos — project decides: gocyclo minimum complexity 15, dupl threshold 80 tokens, revive file-length limit 500, argument limit 6, control-nesting limit 4 (all read from `product-backend/.golangci.yml`, 2026-12-30). A target writes its chosen numbers in its config or layout data and cites them by key in prose.

Anti-patterns: enabling a preset with no per-linter row; a forbidden pattern written as an analyzer when `forbidigo`/`depguard` config states it; a threshold number repeated in docs prose.

## 5. Custom rule mechanism

Custom analyzers are rung 3 (last resort) in the §4 ladder. Decision rule in one line: config-declared forbidden patterns first (`forbidigo` for calls, `depguard` for packages — rung 1); a whole-repo gate second when the fact is tree-wide (rung 2); a `go/analysis` analyzer last, only for typed AST shape.

Per custom analyzer, the author records in the inventory (§15) a three-line justification stating why rungs 1–2 were insufficient:

1. Rung 1 result: the stock linter or config pattern attempted, and the exact capability it lacks.
2. Rung 2 result: the whole-repo gate shape attempted, and the exact capability it lacks.
3. Rung 3 acceptance: the named typed-AST gap the analyzer closes.

Mechanism:

- Host: one multichecker binary (`tools/erplint` shape). `main` answers `-V=full` for `go vet -vettool` and otherwise delegates to `multichecker.Main` over the registered analyzer list. Evidence: `product-backend/tools/erplint/main.go` (read 2026-12-30).
- Registration: one `analyzers(...)` list function. A rule absent from the list does not exist. Evidence: the list in the same file, with test-facts wiring for test-body analyzers.
- Data access: analyzers load the single-source `tools/layout.json` through a shared loader; a missing layout file is an error, never a silent skip. Evidence: `product-backend/tools/erplint/layout.go`.
- Fix hint mandatory: every report message names the wrong and the fix in one sentence. Evidence shape: the secret-compare analyzer message in `product-backend/tools/erplint/secretcompare.go`.
- Test beside rule: `analysistest.Run` over `testdata/<analyzer>` directories, plus unit tests for helper logic. Evidence: `product-backend/tools/erplint/erplint_test.go`.
- Output contract: analyzer name plus message through `go vet` diagnostics; exit code from the vet run.

Worked example in templates: `example-analyzer.go.tmpl` (secret-compare shape based on `product-backend/tools/erplint/secretcompare.go`) with an `analysistest` skeleton. The skeleton carries a LAST RESORT header.

## 6. Import/module boundaries

Layer model: `tools/layout.json` key `layers` — each entry carries `id`, `path`, and `mayImport` layer ids. Evidence: `product-backend/tools/layout.json` (read 2026-12-30) with a layer table and a header note in `.golangci.yml` stating that depguard repeats only the rules the data file marks for it and layer rules belong to the analyzer layer.

Enforcement split by rung:

| Edge kind | Mechanism | Rung |
| --- | --- | --- |
| Banned package anywhere, or banned package per file class | `depguard` rules in `.golangci.yml`, mirroring `forbiddenImports` entries marked for depguard in `layout.json` | 1 |
| Banned call shape with types (`analyze-types: true`) | `forbidigo` patterns in `.golangci.yml` | 1 |
| Layer direction decided from typed import facts | Layers analyzer reading `layout.json` | 3, with recorded justification |
| Module-to-module reachability and dependency ceilings | Whole-repo gate reading `layout.json` (`moduleDependencies` shape) | 2 |

Data home: `tools/layout.json` keys `layers`, `forbiddenImports` (each entry: id, packages, allowed/forbidden path classes, reason, enforcedBy marker naming rung 1 or rung 3), `modules`, `generatedCode`.

Violation message format: analyzer reports carry analyzer name and fix sentence (§5); gate findings print `path:line: gate: wrong: fix` (§7).

Domain note: audience/realm layer ids are §13 slots. The mechanism ships; the layer names come from the target owner.

## 7. Whole-repo mechanisms

Gate binary shape (rung 2): one command with named subcommands, a `finding` type carrying file, line, gate name, and message, printed as `path:line: gate: what is wrong: what to do`; any finding exits 1. Evidence: header and `finding.String()` in `product-backend/tools/repogate/main.go` (read 2026-12-30). Subcommand names in the evidence repo cover file names, table ownership, duplicated helpers, unused exports, build-tag agreement, SQL text rules, audit-route reachability, container naming, test duplication, package size, and module dependencies.

| Mechanism | Shape | Command (target wiring) | Data key |
| --- | --- | --- | --- |
| Structure and naming facts (file names, role suffixes, package names) | Gate subcommand reading the tree | `repogate names` inside `check-full` | `layout.json` layers and name-rule keys |
| Ownership facts (which package may touch which table/resource) | Gate subcommand with a register in layout data | `repogate <owner-gate>` inside `check-full` | `layout.json` owner keys (`SLOT_` per target domain) |
| Dead code | Whole-program dead-code tool over all packages with lint build tags | Dead-code stage inside `check-full` | Lint build tags in `layout.json` (`lintedBuildTags` shape) |
| Duplication | Stock `dupl` per package (rung 1) plus gate-side duplicate-function and test-duplication checks (rung 2) | Stock stage in fast/full; gate stages in `check-full` | Threshold keys in `.golangci.yml` settings and `layout.json` |
| Generated drift | Regenerate into a temp tree, diff against disk and index, fail on untracked files in generated dirs | `scripts/gen-drift.sh <generated dirs>` as the first `check-full` step and the fast variant in `check-fast` | `layout.json` key `generatedCode` |
| Derived facts drift | Derived JSON regenerated and compared (`git diff --exit-code` posture) | Facts stage inside `check-full` | `layout.json` derived-file keys |

Staged versus whole-tree discipline: `check-fast` runs per-package lint, formatter check, and the fast generated-drift step. Whole-repo subcommands run in `check-full`. The per-mechanism line is recorded in the inventory (§15).

Environment rule: a whole-repo step that needs a sibling tree or a network source names the missing input and fails. The evidence fast/full split never converts a missing input into a pass; a target adopts the same posture for every §7 row.

## 8. Size/coverage ratchets

Single-source data: `tools/layout.json` `packageSize` object (ceilings `maxFiles`, `maxLines`, `maxTestFiles` plus a `baseline` list) and `tools/coverage-floors.json`. Evidence read 2026-12-30: `product-backend/tools/layout.json`, `product-backend/tools/coverage-floors.json`.

Example starting points seen in evidence repos — project decides: package ceilings of 40 files, 4500 lines, 80 test files per package; default coverage floor 85 percent with per-package floor entries. A target records its own numbers in `layout.json` / `coverage-floors.json` and cites keys in prose.

Mechanisms:

- Package size: gate reports a package above a ceiling, or above its baseline entry number. A baseline entry at or below the ceiling passes the ceiling holds. An entry above the tree count is a note, not a failure. Update command (`pkgsize -update` shape) rewrites baseline numbers to the tree and adds no entry: a person writes new entries with reasons. Evidence: `packageSize.description` in `product-backend/tools/layout.json`.
- Function size and complexity: stock settings in `.golangci.yml` (§4) plus a layout-driven size analyzer where the target records the need (rung 3 justification required).
- Coverage floors: per-package floors with a `defaultFloor`; a package with no entry inherits the default. Floors only rise: the update command raises a floor to the measured value and refuses a decrease. Evidence: description field of `product-backend/tools/coverage-floors.json`.
- New-package rule: a new package receives the default floor and ceilings at creation; absence of a floor entry never passes silently.

Update discipline: baseline and floor update commands refuse growth beyond policy and refuse floor decreases. Hand edits that grow a baseline fail the checker recomputation in `check-full`.

## 9. Exemptions

Suppression ban: the directive analyzer contract forbids comments that switch a check off across every directive dialect the pinned linters honour, plus linkname escape and ignore build tags. Evidence: `product-backend/tools/erplint/nodirective.go` (read 2026-12-30). Stock support: `nolintlint` with explanations and specific linters required and unused allowances refused (§4 settings). Generated code carries no suppression comment.

Registry (sole escape path): analyzer exemption entries in `layout.json` key `lintExemptions.entries`, each row carrying `rule`, `path`, `what`, `reason` (evidence shape in `product-backend/tools/layout.json`). Target registry contract adds the shared fields from the core references: owner and expiry ride in the same entry object.

Commands and failures:

- List: `make list-exemptions` equivalent prints every exemption kind — analyzer entries, lint exclusions, low floors, declared differences — each with place and reason. Evidence: `list-exemptions` target in `product-backend/Makefile`.
- Gate check: a whole-repo exemptions subcommand fails on an entry with no reason, an expired entry, or a stale entry matching no finding. Evidence shape: `repogate exemptions` and `lintexemptions` files in `product-backend/tools/repogate/`.
- Missing owner or expiry: registry validation fails in `check-full`.

## 10. Enforcement wiring

Entrypoints (target names fixed by contract) and evidence mapping:

| Contract entrypoint | Target implementation | Evidence-repo equivalent |
| --- | --- | --- |
| `lint-edited-file` | `scripts/lint-edited-file.sh <path>...` or stdin-JSON hook mode: format the edited files, lint each edited package once (stock linter plus analyzer binary), exit 2 on findings, output capped at 40 lines | `product-backend/scripts/lint-edited-file.sh` (read 2026-12-30) |
| `check-fast` | `make check-fast` — formatter check, stock lint, analyzer run, and the fast generated-drift step; the steps of `check` that compile no test | `check-fast` target in `product-backend/Makefile` |
| `check-full` | `make check` — generated drift first, then test compile, whole-repo gates, stock lint, analyzers, vulnerability scan, format check, function-link gate, script tests | `check` target in `product-backend/Makefile` |

Wiring rules:

- Makefile is the single entry surface for people, agents, and CI. Tool binaries resolve through one runner script that builds pinned tools from separate tools modules into hash-named binaries under `build/bin`; no hand-installed linter binary participates. Evidence: `product-backend/scripts/lint-tool.sh`, `product-backend/tools/*.mod`.
- Git hooks: pre-commit runs the fast gate plus lint on staged packages; pre-push runs the full gate. Evidence: `product-backend/.githooks/pre-commit`, `product-backend/.githooks/pre-push` (read 2026-12-30). Hook comment discipline: the evidence pre-commit records its working-tree-versus-index shortcut in a header comment; a target records the same posture choice in its hook and inventory (§15).
- Agent post-edit hook: stdin JSON carries the edited file path (`tool_input.file_path` shape in the evidence script); hook mode stays quiet for files outside the repo; findings print to stderr with a line cap and exit 2; a file the formatter rewrote is named on stderr as an edit-loop note, not a finding.
- Analyzer execution: `go vet -vettool` caching applies when the runner drives analyzers through vet; the Makefile `lint-erp` equivalent runs the analyzer binary over all packages in the full gate with lint build tags.
- CI: ask the provider at discover time. Default none installs no CI file and leaves pre-push as the top gate. A selected provider installs the matching optional template; the CI step runs `check-full` (`make check`) and nothing else. Evidence repos carry no CI config in tree (checked 2026-12-30: no `.github/`, no `.gitlab-ci.yml` under `product-backend/`); hook-only enforcement without CI is a named §14 limit.
- No silent skip: a missing sibling tree, an unavailable vulnerability source, or a missing tool binary fails the running gate with a named cause. A gate step for a tool directory that does not exist prints a skip line in the evidence shape for optional tools only; the three contract entrypoints and every §7 mechanism a target adopts never skip silently.

## 11. Self-tests of guards

- Location rule: analyzer tests beside analyzers (`analysistest` over `testdata/<analyzer>`), gate subcommand tests beside gate code, script tests for entrypoint scripts in throwaway repositories. Evidence: `product-backend/tools/erplint/erplint_test.go`, `product-backend/tools/repogate/*_test.go`, `scripts/test-scripts.sh` run by the `test-scripts` Makefile target.
- Runner: `go test ./tools/...` for guard code, plus the script-test target inside `check-full`.
- Coverage per mechanism: every analyzer has analysistest cases in `testdata/<analyzer>`; every gate subcommand has table tests in the evidence shape; the layout loader failure (missing file) has a test; the registry stale check has a test; baseline update refusal has a test through the gate test files.
- Planted-fault verification (seed model): a fault-plan runner applies deliberate faults through `go test -overlay` style injection and reports which faults the test suite catches. Evidence: `plant` target and `product-backend/tools/plant/run.sh` (read 2026-12-30) — exit 0 when every fault is caught, 1 when a fault passes, 2 when nothing was judged. A target adopts the same three-exit contract for its §12 seeds at the test level, and the analyzer/gate seeds at the lint level.
- Test-quality guards as analyzers: test-body, test-size, and test-tier analyzer shapes (evidence names in `product-backend/tools/erplint/testbody.go`, `testsize.go`, `testtier.go`) with ceilings keyed by build-tag tier in layout data.

## 12. Seed verification recipe

Table lives in `seeds/README.md` in this profile. Recipe:

1. Clean-tree pass: run `check-fast` and `check-full` with no seed copied in. Both exit 0 (registered exemptions report by rule and path).
2. Per-seed fail: copy one seed into the matching package class, run the seed command, confirm the expected exit or finding signature, revert the copy. Seed removal is part of this step: the copy leaves the tree and no seed stays in application scope.
3. False-positive probes: add each probe file, run its entrypoint, confirm exit 0.
4. Post-edit hook test: feed a sample stdin JSON record naming a violating file to `lint-edited-file`; confirm exit 2 and capped output. Repeat on a probe; confirm exit 0.
5. Planted-fault pass: run the fault-plan runner shape from §11 over the target fault list; every fault must be caught.
6. Entrypoint dry run: invoke all three entrypoints by name on the clean tree.

Seed classes shipped in `seeds/`: stock lint, type/vet gate, custom analyzer, boundary, size, suppression, test-quality. Probe classes: clean routed call through the slot writer, clean test with assertions, clean constant-time secret comparison.

## 13. Domain slots

| Slot | Value type | Owner in target | Consuming mechanism |
| --- | --- | --- | --- |
| `SLOT_GO_MODULE` | Go module path string | Target tech lead | `layout.json` `goModule`, analyzer package matching |
| `SLOT_MODULE_PATH` | Module path prefix for formatters | Target tech lead | `.golangci.yml` gofumpt settings |
| `SLOT_BUILD_TAG` | Build tag values linted like normal code | Target tech lead | `layout.json` `lintedBuildTags`, runner flags |
| `SLOT_LAYER_ID` / `SLOT_LAYER_PATH` / `SLOT_ALLOWED_LAYER_ID` | Layer ids, path globs, allowed imports | Target architect | `layout.json` `layers`, §6 analyzers and gates |
| `SLOT_FORBIDDEN_CALL` / `SLOT_FORBIDDEN_MESSAGE` | Call pattern and message prefix | Target architect | `forbidigo` settings (rung 1) |
| `SLOT_BANNED_PACKAGE` / `SLOT_BANNED_DESC` | Package pattern and reason | Target architect | `depguard` settings (rung 1) |
| `SLOT_LAYER_PACKAGE_GLOB` | File-class globs for per-class depguard rules | Target architect | `depguard` settings |
| `SLOT_CLOCK_PACKAGE` | Clock owner package path | Target domain owner | `layout.json` `clockPackage`, forbidden direct time calls |
| `SLOT_PACKAGE_PATH` | Package directory path | Target tech lead | `packageSize.baseline`, coverage floors |
| `SLOT_GENERATED_DIR` / `SLOT_GENERATE_COMMAND` | Generated dir globs and regeneration command | Target tech lead | `layout.json` `generatedCode`, gen-drift gate |
| `SLOT_GOLANGCI_VERSION` | Pinned tool version | Target tech lead | `tools/golangci-lint.mod` |
| `SLOT_ANALYZER_NAME` | Analyzer name string | Target tech lead | §5 registration |
| `SLOT_MAX_OUTPUT_LINES` | Hook output cap integer | Target tech lead | `lint-edited-file.sh.tmpl` |
| `SLOT_GOCYCLO_MIN`, `SLOT_DUPL_THRESHOLD`, `SLOT_FILE_MAX`, `SLOT_ARG_LIMIT`, `SLOT_NESTING_LIMIT`, `SLOT_DEFAULT_FLOOR`, `SLOT_PACKAGE_FLOOR` | Threshold numbers, owner-chosen | Target tech lead | `.golangci.yml` settings, `layout.json`, coverage floors |
| `SLOT_MAX_FILES`, `SLOT_MAX_LINES`, `SLOT_MAX_TEST_FILES` | Package size ceilings | Target tech lead | `layout.json` `packageSize` |
| Audience/realm names | Layer ids per audience | Target domain owner | §6 layer table |
| Audit API name | Function/module name | Target domain owner | §5 analyzer or §7 gate reachability check |
| Error type and writer names | Type, writer, and construction API names | Target domain owner | `forbidigo` patterns, §5 analyzers |
| Money type name | Type name and rules | Target domain owner | §5 analyzer where typed-AST is required |
| Naming vocabulary terms | Banned and required name parts | Target domain owner | `layout.json` name-rule keys, §7 gate |

Template-local placeholders (bound at install time by the target tech lead): description strings `SLOT_LAYOUT_DESCRIPTION`, `SLOT_PACKAGESIZE_DESCRIPTION`, `SLOT_COVERAGE_DESCRIPTION`, `SLOT_EXEMPTIONS_DESCRIPTION`, `SLOT_FUNCTIONS_DESCRIPTION`; registry fields `SLOT_EXEMPT_PATH`, `SLOT_EXEMPT_WHAT`, `SLOT_REASON_ONE_SENTENCE`, `SLOT_OWNER`, `SLOT_REVIEW_DATE`; baseline numbers `SLOT_BASELINE_FILES`, `SLOT_BASELINE_LINES`, `SLOT_BASELINE_TEST_FILES`, `SLOT_BASELINE_REASON`; tool pinning `SLOT_TOOLS_MODULE`, `SLOT_GO_VERSION`, `SLOT_ANALYZER_TOOL`; gate skeleton identifiers `SLOT_GATE_NAME`, `SLOT_GATE_FUNC`, `SLOT_BINARY_NAME`, `SLOT_FORBIDDEN_LINK_PACKAGE`, `SLOT_FORBIDDEN_IMPORT_ID`; seed fixture identifiers `SLOT_SEED_ERROR_TEXT`, `SLOT_SEED_FORMAT`, `SLOT_SEED_STRING_VALUE`, `SLOT_SEED_SUPPRESSION_REASON`, `SLOT_PROBE_MESSAGE` are inert example labels inside fixtures and may stay literal in the copied seed.

Excluded example values — never copied as defaults: evidence-repo module and package paths, evidence layer ids, evidence baseline numbers in `packageSize` and coverage floors, evidence exemption entries, evidence forbidden-call list contents. Mechanism shapes and data keys only.

## 14. Known limits

| Limit | Affected mechanism | Behaviour |
| --- | --- | --- |
| Indirection through helpers: a banned call reached through a same-package helper with a different name evades direct pattern matching | `forbidigo` patterns (§6), §5 analyzers matching direct calls | Label `partial`; compensating layer is the analyzer or gate rule written for the helper shape, labelled partial until its own seed passes |
| Indirection through interfaces: a call dispatched through an interface value hides the concrete implementation from layer and purity analyzers | §6 layers analyzer, service-purity shaped rules | Label `partial` for the affected rule |
| Indirection through variables and function values: a call expression whose function is a variable or parameter escapes typed call matching | §5 analyzers, §6 patterns | Label `partial`; the inventory names the exact expression shapes covered |
| Reflective construction of values defeats name-based rules | §5 name-based analyzers (secret-compare shape) | Label `partial`; banned-package config covers the reflective packages per layer where adopted |
| Generated code excluded from size and coverage counts by glob | §7, §8 | Drift gate covers tracked generated dirs; limit labelled `partial` for hand-edited files inside a generated glob |
| Hook-only enforcement with no CI provider: `--no-verify` bypasses local hooks | §10 | Named limit; pre-push full gate remains the top gate |
| Offline vulnerability scan unavailable | §10 `vuln` equivalent | Gate fails blocked with a named cause; never a silent pass |
| Shallow clone or missing sibling tree breaks derived-facts and coverage grouping steps | §7, §8 | Gate fails with a named missing input |
| Working-tree fast gate reads disk state for staged files in the evidence hook shape | §10 `check-fast` | Posture recorded in hook header and inventory; full gate decides merges |

Partial honesty rule: every limit row names its rule or mechanism in the inventory with status `partial`. Evidence discipline: `product-backend/docs/lint-rule-matrix.md` (read 2026-12-30) labels rows partial and names the gap after the label; a target inventory follows the same shape.

## 15. Docs generated for target project

Generated doc: `docs/lint-rule-matrix.md` in the target project. Evidence shape: `product-backend/docs/lint-rule-matrix.md` (read 2026-12-30) with category counts, per-category tables, and a **Partial** marker naming the gap on partial rows.

Columns: rule | category (`stock`, `analyzer`, `gate`, `compiler`, `test`, `not-applicable`, `deferred`, `open`) | enforced-by (config setting, analyzer name, or gate subcommand) | entrypoint | status.

Status labels:

| Label | Definition |
| --- | --- |
| enforced (full) | A gate fails on violation, proven by a §12 seed; no marker |
| `partial` | Enforcement exists with a named gap from §14; the gap text follows the label |
| `prose-only` | Guidance text only; no gate |
| `not-applicable` | The rule class has no target in this language or project |
| `deferred` | Adopted later with a trigger named in the doc |
| `open` | Gap accepted with an owner; no enforcement |

Generation method: hand-written table derived from the three configs (`layout.json`, `.golangci.yml`, analyzer registration) and rechecked whenever a rung decision (§4) changes. Counts in the doc header are recomputed from the rows with the counting command recorded in the doc, following the evidence doc shape.
