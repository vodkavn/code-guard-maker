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

| Template file | Surface | Target path | Slot values |
| --- | --- | --- | --- |
| `templates/.golangci.yml.tmpl` | backend | `.golangci.yml` | `SLOT_MODULE_PATH`, `SLOT_BUILD_TAG`, `SLOT_GOCYCLO_MIN`, `SLOT_DUPL_THRESHOLD`, `SLOT_FILE_MAX`, `SLOT_ARG_LIMIT`, `SLOT_NESTING_LIMIT`, `SLOT_FORBIDDEN_CALL`, `SLOT_FORBIDDEN_MESSAGE`, `SLOT_BANNED_PACKAGE`, `SLOT_BANNED_DESC`, `SLOT_LAYER_PACKAGE_GLOB` |
| `templates/layout.json.tmpl` | backend | `tools/layout.json` | `SLOT_GO_MODULE`, `SLOT_LAYER_ID`, `SLOT_LAYER_PATH`, `SLOT_ALLOWED_LAYER_ID`, `SLOT_PACKAGE_PATH`, `SLOT_MAX_FILES`, `SLOT_MAX_LINES`, `SLOT_MAX_TEST_FILES`, `SLOT_GENERATED_DIR`, `SLOT_CLOCK_PACKAGE` |
| `templates/coverage-floors.json.tmpl` | backend | `tools/coverage-floors.json` | `SLOT_PACKAGE_PATH`, `SLOT_DEFAULT_FLOOR`, `SLOT_PACKAGE_FLOOR` |
| `templates/tools/golangci-lint.mod.tmpl` | backend | `tools/golangci-lint.mod` | `SLOT_GOLANGCI_VERSION` |
| `templates/scripts/lint-tool.sh.tmpl` | backend | `scripts/lint-tool.sh` | Hash-named binary runner skeleton (§10) |
| `templates/scripts/lint-edited-file.sh.tmpl` | backend | `scripts/lint-edited-file.sh` | `SLOT_MAX_OUTPUT_LINES` |
| `templates/scripts/gen-drift.sh.tmpl` | backend | `scripts/gen-drift.sh` | `SLOT_GENERATED_DIR`, `SLOT_GENERATE_COMMAND` |
| `templates/erplint/main.go.tmpl` | backend | `tools/erplint/main.go` | `SLOT_ANALYZER_NAME` registration (rung 3, last resort) |
| `templates/erplint/example-analyzer.go.tmpl` | backend | `tools/erplint/<analyzer>.go` | Secret-compare shaped example analyzer (rung 3) |
| `templates/erplint/example-analyzer_test.go.tmpl` | backend | `tools/erplint/<analyzer>_test.go` | `analysistest` skeleton (rung 3) |
| `templates/repogate/main.go.tmpl` | backend | `tools/repogate/main.go` | Whole-repo gate skeleton with finding format (rung 2) |
| `templates/Makefile.tmpl` | backend | `Makefile` | Target wiring for §10 entrypoints |
| `templates/hooks/pre-commit.tmpl` | backend | `.githooks/pre-commit` | Calls `check-fast` |
| `templates/hooks/pre-push.tmpl` | backend | `.githooks/pre-push` | Calls `check-full` |
| `templates/ci/github-check.yml.tmpl` | backend | OPTIONAL `.github/workflows/check.yml` | Calls `check-full`; installs only when the owner selects GitHub |
| `templates/ci/gitlab-check.yml.tmpl` | backend | OPTIONAL `.gitlab-ci.yml` | Calls `check-full`; installs only when the owner selects GitLab |

| `templates/tools/covfloor/main.go.tmpl` | `tools/covfloor/main.go` | `SLOT_COVERAGE_PROFILE` semantics in header; floors data keys (rung 2) |
| `templates/scripts/judge-tests.sh.tmpl` | `scripts/judge-tests.sh` | `SLOT_JUDGE_SHARE` (package time share percent, default 70 in template) |
| `templates/tools/plant/main.go.tmpl` | `tools/plant/main.go` | Faults-file format in header; three-exit contract (rung 2 test stage) |
| `templates/tools/buildsize/main.go.tmpl` | `tools/buildsize/main.go` | `functions` layout entry checks (rung 2) |
| `templates/scripts/test-scripts.sh.tmpl` | `scripts/test-scripts.sh` | `SLOT_GUARD_TOOL_PACKAGES`, `SLOT_SCRIPT_TESTS` |
| `templates/erplint/layout.go.tmpl` | `tools/erplint/layout.go` | `SLOT_LAYOUT_PATH` loader (rung 3 support) |
| `templates/erplint/layout_test.go.tmpl` | `tools/erplint/layout_test.go` | Loader fixture test with temp-dir layout |
| `templates/repogate/walk.go.tmpl` | `tools/repogate/walk.go` | `SLOT_LAYOUT_PATH` walker shared by gates (rung 2) |
| `templates/repogate/gates/names.go.tmpl` | `tools/repogate/names.go` | Worked gate: file/package/schema naming (rung 2) |
| `templates/repogate/gates/names_test.go.tmpl` | `tools/repogate/names_test.go` | Temp-tree fixture test for the names gate |
| `templates/contract-tests/route-inventory.json.tmpl` | `test/contract/route-inventory.json` (target chooses test root) | `SLOT_ROUTE_ID`, `SLOT_ROUTE_METHOD`, `SLOT_ROUTE_PATH`, `SLOT_GUARD_ID`, expectation slots |
| `templates/contract-tests/route_guards_test.go.tmpl` | `test/contract/route_guards_test.go` (target chooses test root) | `SLOT_CONTRACT_TEST_PACKAGE`, `SLOT_ROUTER_BUILDER`, `SLOT_ROUTE_INVENTORY`, `SLOT_PATH_PARAM_VALUE` |
| `templates/tools/govulncheck.mod.tmpl` | `tools/govulncheck.mod` | `SLOT_GOVULNCHECK_VERSION` pinned tools module |
| `templates/tools/deadcode.mod.tmpl` | `tools/deadcode.mod` | `SLOT_DEADCODE_VERSION` pinned tools module |

Placeholder rule: every `SLOT_` string in a template binds to a §13 slot or a §3 value source. Template order follows the §4 ladder: `.golangci.yml` (rung 1) first, whole-repo gate and data templates (rung 2) next, `erplint/` templates (rung 3) last with a LAST RESORT header. Every row carries surface `backend`: this profile is backend-only (section 1).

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

Loader wiring pattern (templates): `templates/erplint/layout.go.tmpl` ships the loader — `findLayoutFile` walks upward from the working directory to `SLOT_LAYOUT_PATH` (default `tools/layout.json`), `loadLayoutFrom` decodes into the typed `layout` struct mirroring `layout.json.tmpl` keys, and `mustLoadLayout()` returns the cached `layoutLoader` handed to every analyzer by the registry in `main.go.tmpl` (`analyzers(load)`). An analyzer with no layout need accepts the loader and ignores it, as the example secret-compare skeleton does — the wiring stays uniform, so adding a data-driven rule later changes the analyzer body, never the registration shape. Missing or malformed layout data fails at load with the file path. `layout_test.go.tmpl` covers the loader with a temp-dir minimal layout (load, missing-file, malformed-file cases).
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

Data home: `tools/layout.json` keys `layers`, `forbiddenImports` (each entry: id, packages, allowed/forbidden path classes, reason, enforcedBy marker naming rung 1 or rung 3), `modules`, `generatedCode`, plus `moduleDependencies` (per-module allowed imports with reasons, read by the moduledeps disposition row below), `subPackageExceptions`, `realmRule`, `flatPackageRule`, `packageNameRules`, `goroutineAllowlist`, `cjkAllowedPackages`, `paginationOwners`, `singleOwners`, `lintedBuildTagsRule` (all present in `layout.json.tmpl` with SLOT values).

Intentionally omitted keys: the `legacy*` family (`legacy`, `legacySyntax`, `legacyPrefixes`, `legacyPrefixesRule`, `legacyPerFile`, `legacyNotPorted`, `legacyExceptionRules`) is omitted from the template — those keys describe a legacy-source mapping ledger for porting projects and belong to the future porting profile (§14 porting disposition), not the base backend profile.

Per-gate disposition for the 13 whole-repo gates (evidence names from `product-backend/tools/repogate/main.go`):

| Gate | Disposition in this profile |
| --- | --- |
| `names` | Worked template: `templates/repogate/gates/names.go.tmpl` (file names, package-name rules, schema-naming vocabulary) with `names_test.go.tmpl` |
| `dbowner` | SLOT parser needed: a statement/table parser plus the target table register (SLOT data); walker supplies parsed files, the SQL shape is target-authored |
| `jettables` | SLOT parser needed: go-jet table declarations matched against the target schema source (SLOT schema path); no generic parser ships |
| `dupfunc` | Walk-helper creatable: function/method body hashing over walker-parsed files |
| `exports` | Walk-helper creatable: exported declarations checked against cross-file references over walker files |
| `buildtags` | Walk-helper creatable: build constraints checked against layout `lintedBuildTags` over walker files |
| `sqltext` | Walk-helper creatable: text rules (data patterns) over query/SQL files under layout globs |
| `auditexplicit` | SLOT parser needed: route-to-audit-call reachability needs a call graph over the target audit API (SLOT); walker is the substrate, the graph is target-authored |
| `containername` | Walk-helper creatable: `docker run` lines in scripts/Makefile must name the container |
| `testdup` | Walk-helper creatable: duplicated-line share over `_test.go` files against a layout ceiling |
| `pkgsize` | Walk-helper creatable: per-package file/line counts over the walker tree against `packageSize` ceilings and baseline entries |
| `moduledeps` | Walk-helper creatable: import scan over walker files checked against layout `moduleDependencies` |
| `exemptions` | Walk-helper creatable: `lintExemptions` entries must carry reasons; `list-exemptions` printing ships in `repogate/main.go.tmpl` |

Violation message format: analyzer reports carry analyzer name and fix sentence (§5); gate findings print `path:line: gate: wrong: fix` (§7).

Domain note: audience/realm layer ids are §13 slots. The mechanism ships; the layer names come from the target owner.

## 7. Whole-repo mechanisms

Gate binary shape (rung 2): one command with named subcommands, a `finding` type carrying file, line, gate name, and message, printed as `path:line: gate: what is wrong: what to do`; any finding exits 1. Evidence: header and `finding.String()` in `product-backend/tools/repogate/main.go` (read 2026-12-30). Subcommand names in the evidence repo cover file names, table ownership, duplicated helpers, unused exports, build-tag agreement, SQL text rules, audit-route reachability, container naming, test duplication, package size, and module dependencies.

| Mechanism | Shape | Command (target wiring) | Data key |
| --- | --- | --- | --- |
| Structure and naming facts (file names, role suffixes, package names) | Gate subcommand reading the tree | `repogate names` inside `check-full` | `layout.json` layers and name-rule keys |
| Ownership facts (which package may touch which table/resource) | Gate subcommand with a register in layout data | `repogate <owner-gate>` inside `check-full` | `layout.json` owner keys (`SLOT_` per target domain) |
| Dead code | Whole-program dead-code tool (`deadcode` via pinned tools module, `templates/tools/deadcode.mod.tmpl`) over all packages with lint build tags; Makefile `deadcode` target fails listing unreachable functions | `make deadcode` stage inside `check-full` only (whole-program cost belongs to the full gate, never `check-fast`) | Lint build tags in `layout.json` (`lintedBuildTags` shape) |
| Duplication | Stock `dupl` per package (rung 1) plus gate-side duplicate-function and test-duplication checks (rung 2) | Stock stage in fast/full; gate stages in `check-full` | Threshold keys in `.golangci.yml` settings and `layout.json` |
| Generated drift | Regenerate into a temp tree, diff against disk and index, fail on untracked files in generated dirs. Makefile wires two speeds: `gen-drift` (full: temp-tree diff + index diff + untracked check) in `check-full`, `gen-drift-fast` (temp-tree diff only) in `check-fast` | `make gen-drift` / `make gen-drift-fast` | `layout.json` key `generatedCode` |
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
| `check-fast` | `make check-fast` — exactly the Makefile template stages: `gen-drift-fast`, `fmt-check`, `lint-functions`, `lint-repo`, `floor-entries` (the steps that compile no test) | `check-fast` target in `product-backend/Makefile` (`FAST_STEPS` shape) |
| `check-full` | `make check-full` — exactly the Makefile template stages: `gen-drift`, then `check-test` (`go test` wrapped by `scripts/judge-tests.sh` + coverage floors), `deadcode`, `lint`, `lint-erp`, `vuln`, `fmt-check`, `lint-functions`, `lint-repo`, `test-scripts` | `check` target in `product-backend/Makefile` (`CHECK_STEPS` shape) |

Makefile target inventory (template `templates/Makefile.tmpl`, surface backend throughout): `fmt`, `fmt-check`, `lint` (config verify + golangci-lint run), `lint-erp` (vettool analyzers), `lint-functions` (buildsize package-link check), `lint-repo` (repogate all), `gen-drift`, `gen-drift-fast`, `vuln` (govulncheck via pinned tools module), `deadcode`, `test` (`scripts/judge-tests.sh`-wrapped `go test`, coverprofile), `cover-floors`, `cover-update` (raise-only), `floor-entries` (profile-free floor listing, fast gate), `check-test` (test then floors, in turn), `test-scripts`, `plant` (faults file, three-exit contract; standalone manual target, not part of `check-full`), `list-exemptions`, `lint-edited-file`, `check-fast`, `check-full`. Fast/full coherence: `check-fast` holds only no-test-compile stages; everything that compiles or runs tests on the `check-full` side (`test`, `check-test`, `deadcode`) lives there, with `scripts/judge-tests.sh` invoked inside the `test` recipe (there is no standalone `judge` target). `plant` is a standalone manual verification target, run directly (`make plant FAULTS=<absolute path>`), and is part of neither `check-fast` nor `check-full`.

Wiring rules:

- Makefile is the single entry surface for people, agents, and CI. Tool binaries resolve through one runner script that builds pinned tools from separate tools modules into hash-named binaries under `build/bin`; no hand-installed linter binary participates. Evidence: `product-backend/scripts/lint-tool.sh`, `product-backend/tools/*.mod`.
- Git hooks: pre-commit runs the fast gate plus lint on staged packages; pre-push runs the full gate. Evidence: `product-backend/.githooks/pre-commit`, `product-backend/.githooks/pre-push` (read 2026-12-30). Hook comment discipline: the evidence pre-commit records its working-tree-versus-index shortcut in a header comment; a target records the same posture choice in its hook and inventory (§15).
- Agent post-edit hook: stdin JSON carries the edited file path (`tool_input.file_path` shape in the evidence script); hook mode stays quiet for files outside the repo; findings print to stderr with a line cap and exit 2; a file the formatter rewrote is named on stderr as an edit-loop note, not a finding.
- Analyzer execution: `go vet -vettool` caching applies when the runner drives analyzers through vet; the Makefile `lint-erp` equivalent runs the analyzer binary over all packages in the full gate with lint build tags.
- CI: ask the provider at discover time. Default none installs no CI file and leaves pre-push as the top gate. A selected provider installs the matching optional template; the CI step runs `check-full` (`make check`) and nothing else. Evidence repos carry no CI config in tree (checked 2026-12-30: no `.github/`, no `.gitlab-ci.yml` under `product-backend/`); hook-only enforcement without CI is a named §14 limit.
- Speed budgets and hook placement: `layout.json` key `speedBudgets` slots (`editLoopMs`, `commitMs`, `pushMs`, optional `perStageMs`) are project-decided starting points. Every Makefile target carries a `# Hook class:` comment (commit-staged | push-full | manual). The commit path (`check-fast`) holds only measured-cheap stages: `gen-drift-fast` (generated dirs only), `fmt-check`, `floor-entries` (profile-free), and `lint-repo` only while its measured time fits the commit budget recorded in the stage table; per-package commit feedback runs through `lint-edited-file` batching over edited packages. Heavy stages are push/CI-only, never commit: test judging (`test`/`check-test`, where `scripts/judge-tests.sh` is invoked inside the `test` recipe — there is no standalone `judge` target), `covfloor` measurement, `vuln` (network), `deadcode`, `lint-functions`. `plant` is manual-only (run directly as `make plant FAULTS=<absolute path>`), never a commit or push stage and not invoked by `check-full`. `check-full` is the push path: every stage whole-repo, durations recorded against the push budget in the stage table (stage | scope | placement | budget | measured). A stage that blows the commit budget gets a placement or scope fix in the same build (staged scoping, changed-package restriction, batching, cache, parallelism, HEAD-diffing, fail-fast, timeouts, pinned binaries).
- No silent skip: a missing sibling tree, an unavailable vulnerability source, or a missing tool binary fails the running gate with a named cause. A gate step for a tool directory that does not exist prints a skip line in the evidence shape for optional tools only; the three contract entrypoints and every §7 mechanism a target adopts never skip silently.

## 11. Self-tests of guards

- Location rule: analyzer tests beside analyzers (`analysistest` over `testdata/<analyzer>`), gate subcommand tests beside gate code, script tests for entrypoint scripts in throwaway repositories. Evidence: `product-backend/tools/erplint/erplint_test.go`, `product-backend/tools/repogate/*_test.go`, `scripts/test-scripts.sh` run by the `test-scripts` Makefile target.
- Runner: `go test ./tools/...` for guard code, plus the script-test target inside `check-full`.
- Coverage per mechanism: every analyzer has analysistest cases in `testdata/<analyzer>`; every gate subcommand has table tests in the evidence shape; the layout loader failure (missing file) has a test; the registry stale check has a test; baseline update refusal has a test through the gate test files.
- Planted-fault verification (seed model): a fault-plan runner applies deliberate faults through `go test -overlay` style injection and reports which faults the test suite catches. Evidence: `plant` target and `product-backend/tools/plant/run.sh` (read 2026-12-30) — exit 0 when every fault is caught, 1 when a fault passes, 2 when nothing was judged. The `plant` target is a standalone manual verification target (`make plant FAULTS=<absolute path>`), not invoked by `check-full`. A target adopts the same three-exit contract for its §12 seeds at the test level, and the analyzer/gate seeds at the lint level.
- Test-quality guards as analyzers: test-body, test-size, and test-tier analyzer shapes (evidence names in `product-backend/tools/erplint/testbody.go`, `testsize.go`, `testtier.go`) with ceilings keyed by build-tag tier in layout data.
- Plant template (`templates/tools/plant/main.go.tmpl`): faults-file blocks (`== file`, `--- old`, `--- new`, `--- end`) plant one fault at a time through a temp `-overlay` copy; the baseline run must pass clean first. Three-exit contract: 0 every fault caught, 1 a fault survived, 2 harness error (malformed block, old text not exactly once, non-Go file, baseline failure). Temp files are removed on exit; the repo is read-only during planting.
- Judge template (`templates/scripts/judge-tests.sh.tmpl`): wraps the gate `go test` command, parses per-package times, and fails on test failure, a package over the share limit (default 70 percent of the `-timeout`, `SLOT_JUDGE_SHARE`), a cache-answered package, or zero tests run. `scripts/judge-tests.sh` is invoked inside the `test` recipe — there is no standalone `judge` target — and `check-test` runs that judged test then the coverage floors in turn.
- Covfloor template (`templates/tools/covfloor/main.go.tmpl`): check mode fails packages below floor from the cover profile; `-update` raises recorded floors to measured values and refuses any lowering; `-entries` prints recorded floors with no profile (the fast-gate `floor-entries` stage).
- Script tests template (`templates/scripts/test-scripts.sh.tmpl`): runs `go test` over the guard tool packages (`SLOT_GUARD_TOOL_PACKAGES`) plus the target-owned script-test command when configured (`SLOT_SCRIPT_TESTS`).

## 12. Seed verification recipe

Table lives in `seeds/README.md` in this profile. Recipe:

1. Clean-tree pass: run `check-fast` and `check-full` with no seed copied in. Both exit 0 (registered exemptions report by rule and path).
2. Per-seed fail: copy one seed into the matching package class, run the seed command, confirm the expected exit or finding signature, revert the copy. Seed removal is part of this step: the copy leaves the tree and no seed stays in application scope.
3. False-positive probes: add each probe file, run its entrypoint, confirm exit 0.
4. Post-edit hook test: feed a sample stdin JSON record naming a violating file to `lint-edited-file`; confirm exit 2 and capped output. Repeat on a probe; confirm exit 0.
5. Planted-fault pass: run the fault-plan runner shape from §11 over the target fault list; every fault must be caught.
6. Entrypoint dry run: invoke all three entrypoints by name on the clean tree.
7. Timing row: time the commit path (`make check-fast`) and push path (`make check-full`) on the clean tree (cold run; `/usr/bin/time -p make check-fast` or per-target timing). Record durations next to the layout `speedBudgets` values in the §10 stage table. Commit path over budget halts until placement or scope changes and the timing passes.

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

Template-local placeholders (bound at install time by the target tech lead): description strings `SLOT_LAYOUT_DESCRIPTION`, `SLOT_PACKAGESIZE_DESCRIPTION`, `SLOT_COVERAGE_DESCRIPTION`, `SLOT_EXEMPTIONS_DESCRIPTION`, `SLOT_FUNCTIONS_DESCRIPTION`; registry fields `SLOT_EXEMPT_PATH`, `SLOT_EXEMPT_WHAT`, `SLOT_REASON_ONE_SENTENCE`, `SLOT_OWNER`, `SLOT_REVIEW_DATE`; baseline numbers `SLOT_BASELINE_FILES`, `SLOT_BASELINE_LINES`, `SLOT_BASELINE_TEST_FILES`, `SLOT_BASELINE_REASON`; tool pinning `SLOT_TOOLS_MODULE`, `SLOT_GO_VERSION`, `SLOT_ANALYZER_TOOL`; gate skeleton identifiers `SLOT_GATE_NAME`, `SLOT_GATE_FUNC`, `SLOT_BINARY_NAME`, `SLOT_FORBIDDEN_LINK_PACKAGE`, `SLOT_FORBIDDEN_IMPORT_ID`; seed fixture identifiers `SLOT_SEED_ERROR_TEXT`, `SLOT_SEED_FORMAT`, `SLOT_SEED_STRING_VALUE`, `SLOT_SEED_SUPPRESSION_REASON`, `SLOT_PROBE_MESSAGE`, `SLOT_SEED_ROUTE_ID`, `SLOT_SEED_UNREGISTERED_PATH`, `SLOT_SEED_WRONG_MAP_NAME` are inert example labels inside fixtures and may stay literal in the copied seed. Layout-appendix placeholders (Part B keys): rules text `SLOT_LINTED_BUILD_TAGS_RULE`, `SLOT_MODULE_NAME_RULE`, `SLOT_PATH_SYNTAX`, `SLOT_LAYER_RULES_TEXT`, `SLOT_SUBPACKAGE_RULE`, `SLOT_REALM_RULE`, `SLOT_FLAT_PACKAGE_RULE`, `SLOT_GOROUTINE_RULE`, `SLOT_GOROUTINE_RULE_TEXT`; module/subpackage data `SLOT_MODULE_NAME`, `SLOT_IMPORTED_MODULE`, `SLOT_MODULE_DEPENDENCY_REASON`, `SLOT_SUBPACKAGE_PATH`, `SLOT_SUBPACKAGE_REASON`, `SLOT_SUBPACKAGE_IMPORT`, `SLOT_GOROUTINE_ALLOW_PATH`, `SLOT_BANNED_PACKAGE_NAME`, `SLOT_BANNED_REASON`, `SLOT_STDLIB_PACKAGE_NAME`, `SLOT_STDLIB_REASON`, `SLOT_CJK_PACKAGE_PATH`, `SLOT_PAGINATION_OWNER_PACKAGE`, `SLOT_SINGLE_OWNER_KIND`, `SLOT_SINGLE_OWNER_PACKAGE`; schema naming `SLOT_SCHEMA_PATH`, `SLOT_VOCABULARY_PATH`, `SLOT_RESERVED_WORD`, `SLOT_GLOSSARY_WORD`; tool pinning `SLOT_GOVULNCHECK_MODULE`, `SLOT_GOVULNCHECK_VERSION`, `SLOT_DEADCODE_MODULE`, `SLOT_DEADCODE_TOOLS_VERSION`, `SLOT_FUNCTION_NAME`; speed budgets `SLOT_SPEED_EDIT_LOOP_MS`, `SLOT_SPEED_COMMIT_MS`, `SLOT_SPEED_PUSH_MS`, `SLOT_STAGE_NAME`, `SLOT_STAGE_BUDGET_MS`; contract expectations `SLOT_EXPECTATION_KIND`, `SLOT_EXPECTATION_DETAIL`.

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

### Named bypasses (Go)

Each bypass below is a concrete shape that passes the named mechanism. Every row carries status `partial` in the inventory for the named rule.

- `json-parse-validated` shape — partial: the checked-struct heuristic recognises decoding into a typed struct; validation hidden behind a helper, an `any` round-trip, or a struct member the checker does not trace passes.
- `portalscope` shape — partial: a scope key held in a variable, inserted under a computed key, or supplied by a helper that never receives the request evades the request-schema scan.
- `secretcompare` — partial: recognition is by operand name (word-split secret vocabulary); a secret under a neutral name, or copied into an innocuous variable first, passes.
- `api-service-no-http` shape — partial: a bare status write through another member name, a wrapped writer, or an interface method named unlike the denied shapes passes the direct-call patterns.
- `api-no-manual-parse` shape — partial: reading `r.Body` directly or headers through a helper is not refused; the patterns name the known parse entry points (decoder, URL params, form reads).
- `dbowner` — partial: a table name held in a variable, a `CopyFrom` bulk path, or SQL text assembled in a shape the statement parser does not model passes the ownership check.
- `preserve-caught-error` / `errcause` shape — partial: a sentinel wrapped with written detail, a domain error built in the failure branch, or an `err == nil` test in a later statement than the producing call passes without the cause chain.
- `testbody` / test-control-flow shape — partial: an assertion helper under a renamed function breaks the traced-helper recognition, so branching or looping through it passes.
- `testsize` — partial: a test body the scanner cannot parse is reported as its own finding class, but no assertion/line number is measured for it; unparseable bodies are visible, never counted as zero.

### Porting disposition

Porting from a legacy codebase is out of scope for this base profile. The port ledger, parity replay, and derived-facts machinery (evidence names in the source Makefile: `port-check` backed by the `portmap` tool, `test-parity`, `lint-repo-facts`) belong to a future porting profile. Trigger: the target project is itself a port of a legacy system with a file-by-file ledger. Until that profile exists, a porting heartbeat in a target uses this base profile for lint gates only and records parity/ledger machinery as `deferred` rows in its §15 inventory.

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

Deferred rows with triggers (explicit disposition, never silent omission):

| Rule intent | Status | Trigger data needed |
| --- | --- | --- |
| Job-wired / orphan-jobs check (every declared job is registered and reached) | `deferred` | A job registry export from the target (job definition sites plus registration sites as data); trigger is that export existing in machine-readable form |
| Unique-index-columns (unique index declarations carry the declared columns) | `deferred` | Schema source with index declarations the target exposes as data; trigger is a schema file in the target declaring indexes |
| Port/parity machinery (port ledger, parity replay, derived-facts comparisons) | `deferred` | The target is a port: legacy file inventory plus a parity harness; owned by the future porting profile (§14 porting disposition) |

Generation method: hand-written table derived from the three configs (`layout.json`, `.golangci.yml`, analyzer registration) and rechecked whenever a rung decision (§4) changes. Counts in the doc header are recomputed from the rows with the counting command recorded in the doc, following the evidence doc shape.
