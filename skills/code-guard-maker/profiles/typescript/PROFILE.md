# TypeScript Profile

Executable guidance for a TypeScript guard-lint system built with an oxlint-family toolchain.
Evidence repos: `product/` (TypeScript) for every mechanism shape in this profile. Paths in §2 name the files read on 2026-12-30.
Target-side entrypoint names are fixed by contract: `lint-edited-file`, `check-fast`, `check-full`. §10 maps each name to its evidence-repo command.

## 1. Detection

Signals, checked in the target tree root:

| Signal | Witness |
| --- | --- |
| `package.json` exists | A package manifest with `scripts` and a package manager field |
| `tsconfig.json` exists at root or per package | A TypeScript project file consumed by `tsc -p` |
| `pnpm-workspace.yaml` exists (optional) | Monorepo with package targets; each target gets its own typecheck project in §10 |

Rules:

- Both `package.json` and at least one `tsconfig.json` select this profile.
- A monorepo selects this profile once per TypeScript package target. Non-TypeScript targets select their own profiles.
- Priority: a tree matching this profile and another language profile is a multi-language target. One profile per language. No row wins over another row.

### Surfaces

Language profile × surface is the selection grid. Every TypeScript target declares surfaces in guard-data (`surfaces.backend`, `surfaces.frontend`, both booleans; the shared surface is implicit and always present):

- `shared` — runs for every target: formatter, oxlint base/type-aware/ratchet configs, custom plugin mechanism, size thresholds + baselines + staged metrics, escape-hatch ratchet, residue, advisories, coverage floors, lint-tests gate (tests are shared), hooks and edit-loop, docs inventory.
- `backend` — runs only when `surfaces.backend` is true: backend structure checker, schema-naming checker, consistency rules carrying `surface: "backend"`, contract tests.
- `frontend` — runs only when `surfaces.frontend` is true: frontend structure checker, consistency rules carrying `surface: "frontend"`, token/catalog slots.

Selection examples:

- Backend-only project (`backend: true, frontend: false`): shared + backend stages run; the frontend structure stage prints `SKIP frontend-structure (no frontend surface)` and passes. Frontend seeds are not copied.
- Frontend-only project (`backend: false, frontend: true`): conversely, backend structure, schema-naming, and contract-test stages print SKIP lines and pass; backend seeds are not copied.
- Fullstack project (both true): every stage runs.

In a monorepo, surfaces are declared per package target with guard-data per target. One package's flags never enable another package's surface stages.

## 2. Canonical toolchain

| Role | Tool | Pin method | Check command | Fix command |
| --- | --- | --- | --- | --- |
| Formatter | oxfmt | Exact version range in `devDependencies` of the target `package.json` | `oxfmt --check .` | `oxfmt --write <paths>` on owned files only |
| Stock linter | oxlint base config | Exact version range in `devDependencies`; config at repo root `.oxlintrc.json` | `oxlint . --max-warnings=0` | `oxlint --fix <paths>` on owned files only |
| Type-aware lint | oxlint `--type-aware` with a separate types config | Same oxlint pin; config `.oxlintrc.types.json` | `oxlint --type-aware --max-warnings=0 -c .oxlintrc.types.json --disable-nested-config <src roots>` | Manual fix per finding |
| Typecheck gate | `tsc` per named project | TypeScript version in `devDependencies`; project list in one runner script | `node scripts/tools/typecheck.mjs <project>...` | Manual fix per finding |
| Custom rules | oxlint `jsPlugins` | Local plugin directory committed in the target repo | Via `.oxlintrc.json` `jsPlugins` entry | Each rule message carries a fix hint |
| Guard tests | `node --test` (Node test runner) | Node version from the target runtime pin | `node --test "scripts/**/*.test.mjs"` | Manual fix per finding |

Docs-verify log:

| Choice | Source consulted | Date |
| --- | --- | --- |
| oxfmt check/write modes, config file `.oxfmtrc.json`, ignore patterns | `product/.oxfmtrc.json`, `product/package.json` scripts `format` / `format:fix` | 2026-12-30 |
| oxlint base config shape: `plugins`, `categories`, `rules`, `overrides`, `jsPlugins` | `product/.oxlintrc.json` | 2026-12-30 |
| oxlint type-aware config as a separate file with `--type-aware` and `--disable-nested-config` | `product/.oxlintrc.types.json`, `product/package.json` script `lint` | 2026-12-30 |
| oxlint ratchet config as a third file with a reduced warn rule set | `product/.oxlintrc.ratchet.json` | 2026-12-30 |
| jsPlugin registration and rule module shape | `product/scripts/oxlint-plugin/index.mjs`, `product/scripts/oxlint-plugin/no-secret-equality.mjs` | 2026-12-30 |
| Rule test shape with `RuleTester` from `oxlint/plugins-dev` | `product/scripts/oxlint-plugin/no-secret-equality.test.mjs` | 2026-12-30 |
| Per-project `tsc` runner with bounded concurrency | `product/scripts/tools/typecheck.mjs`, `product/.lintstagedrc.js` | 2026-12-30 |
| Post-edit hook stdin JSON, exit 2, output cap | `product/scripts/tools/lint-edited-file.mjs`, `product/.claude/settings.json` | 2026-12-30 |
| Husky pre-commit / pre-push and lint-staged mapping | `product/.husky/pre-commit`, `product/.husky/pre-push`, `product/.lintstagedrc.js` | 2026-12-30 |

Explicit statement: toolchain claims in this profile rest on the workspace files in the table above, read on 2026-12-30. No external documentation lookup was performed for this profile batch. A target project re-verifies versions against current tool documentation at adoption time and records the result in its own inventory doc (§15).

## 3. Config templates

Install rule for every row: copy the template into the target project, strip the `.tmpl` suffix, replace every `SLOT_` value. A template with a live config name never sits inside this skill repo.

| Template file | Surface | Target path | Slot values |
| --- | --- | --- | --- |
| `templates/.oxfmtrc.json.tmpl` | shared | `.oxfmtrc.json` | `SLOT_IGNORE_PATTERN`, `SLOT_GENERATED_GLOB` |
| `templates/.oxlintrc.json.tmpl` | shared | `.oxlintrc.json` | `SLOT_PLUGIN_PATH`, `SLOT_LAYER_GLOB`, `SLOT_FORBIDDEN_IMPORT`, `SLOT_DESTINATION` |
| `templates/.oxlintrc.types.json.tmpl` | shared | `.oxlintrc.types.json` | `SLOT_ALLOWED_THROW_TYPE` |
| `templates/.oxlintrc.ratchet.json.tmpl` | shared | `.oxlintrc.ratchet.json` | `SLOT_PLUGIN_PATH` |
| `templates/guard-data.json.tmpl` | shared | `scripts/guard-data.json` | Threshold keys and layer globs; see §8 and §13 |
| `templates/coverage-floors.json.tmpl` | shared | `scripts/baselines/coverage/coverage-floors.json` | `SLOT_MODULE_PATH`, project-decided floor numbers |
| `templates/exemptions.json.tmpl` | shared | `scripts/baselines/exemptions.json` | Registry entry shape; see §9 |
| `templates/lint-edited-file.mjs.tmpl` | shared | `scripts/tools/lint-edited-file.mjs` | `SLOT_SRC_GLOB`, `SLOT_TYPES_CONFIG`, `SLOT_MAX_OUTPUT_LINES` |
| `templates/check-fast.mjs.tmpl` | shared | `scripts/tools/check-fast.mjs` | `SLOT_SRC_ROOTS` |
| `templates/check-full.mjs.tmpl` | shared | `scripts/tools/check-full.mjs` | `SLOT_SRC_ROOTS` |
| `templates/typecheck.mjs.tmpl` | shared | `scripts/tools/typecheck.mjs` | `SLOT_TSC_PROJECT_NAME`, `SLOT_TSC_PROJECT_DIR`, `SLOT_TSC_CONFIG` |
| `templates/.lintstagedrc.js.tmpl` | shared | `.lintstagedrc.js` | `SLOT_PACKAGE_DIR`, `SLOT_TSC_PROJECT_NAME` |
| `templates/oxlint-plugin/index.mjs.tmpl` | shared | `scripts/oxlint-plugin/index.mjs` | `SLOT_PLUGIN_NAME`, `SLOT_RULE_ID`, `SLOT_RULE_MODULE` |
| `templates/oxlint-plugin/example-rule.mjs.tmpl` | shared | `scripts/oxlint-plugin/<rule>.mjs` | Rule body; fix hint mandatory |
| `templates/oxlint-plugin/example-rule.test.mjs.tmpl` | shared | `scripts/oxlint-plugin/<rule>.test.mjs` | Valid and invalid cases; test beside rule |
| `templates/oxlint-plugin/fix-hints.mjs.tmpl` | shared | `scripts/oxlint-plugin/fix-hints.mjs` | `SLOT_RULE_ID` per hint entry |
| `templates/hooks/pre-commit.tmpl` | shared | `.husky/pre-commit` | Calls `check-fast` |
| `templates/hooks/pre-push.tmpl` | shared | `.husky/pre-push` | Calls `check-full` |
| `templates/ci/github-check.yml.tmpl` | shared | OPTIONAL `.github/workflows/check.yml` | Calls `check-full`; installs only when the owner selects GitHub |
| `templates/ci/gitlab-check.yml.tmpl` | shared | OPTIONAL `.gitlab-ci.yml` | Calls `check-full`; installs only when the owner selects GitLab |
| `templates/scripts/shared/baseline.mjs.tmpl` | shared | `scripts/shared/baseline.mjs` | Shrink-only baseline plumbing for every script stage |
| `templates/scripts/shared/metrics.mjs.tmpl` | shared | `scripts/shared/metrics.mjs` | Approximate source metrics for the size stages |
| `templates/scripts/shared/walk.mjs.tmpl` | shared | `scripts/shared/walk.mjs` | File walking, guard-data loading, regex import scan |
| `templates/scripts/consistency/check-consistency.mjs.tmpl` | shared | `scripts/consistency/check-consistency.mjs` | Registry-driven checker over guard-data `consistency` rules |
| `templates/scripts/structure/check-backend-structure.mjs.tmpl` | backend | `scripts/structure/check-backend-structure.mjs` | Required dirs/files, fan-out, forbidden exports, cycles |
| `templates/scripts/structure/check-frontend-structure.mjs.tmpl` | frontend | `scripts/structure/check-frontend-structure.mjs` | Feature shape, ui-closed consumers, token ledger, stories |
| `templates/scripts/structure/check-schema-naming.mjs.tmpl` | backend | `scripts/structure/check-schema-naming.mjs` | Vocabulary-driven schema naming (map/reserved/words/patterns) |
| `templates/scripts/size/check-size-baselines.mjs.tmpl` | shared | `scripts/size/check-size-baselines.mjs` | Per-target thresholds vs shrink-only baselines |
| `templates/scripts/size/lint-metrics.mjs.tmpl` | shared | `scripts/size/lint-metrics.mjs` | Staged-scope new/grown-only metric gate |
| `templates/scripts/ratchet/check-ratchets.mjs.tmpl` | shared | `scripts/ratchet/check-ratchets.mjs` | Escape-hatch pattern counts + jscpd duplication ratchet |
| `templates/scripts/residue/check-residue.mjs.tmpl` | shared | `scripts/residue/check-residue.mjs` | knip runner, allowlist staleness, counted-noise baseline |
| `templates/scripts/residue/knip.json.tmpl` | shared | `scripts/residue/knip.json` | `SLOT_ENTRY_GLOB`, `SLOT_PROJECT_GLOB`, `SLOT_KNIP_IGNORE_GLOB` |
| `templates/scripts/residue/residue-allowlist.json.tmpl` | shared | `scripts/residue/residue-allowlist.json` | `SLOT_ALLOWLIST_SECTION`, `SLOT_ALLOWLIST_KEY`, `SLOT_REASON_ONE_SENTENCE` |
| `templates/.jscpd.json.tmpl` | shared | `.jscpd.json` | `SLOT_JSCPD_MIN_LINES`, `SLOT_JSCPD_MIN_TOKENS`, `SLOT_JSCPD_THRESHOLD`, `SLOT_JSCPD_IGNORE_GLOB` |
| `templates/scripts/security/check-lockfile-advisories.mjs.tmpl` | shared | `scripts/security/check-lockfile-advisories.mjs` | Lockfile/advisory slots from guard-data `advisories` |
| `templates/scripts/test-quality/check-coverage-floors.mjs.tmpl` | shared | `scripts/test-quality/check-coverage-floors.mjs` | Summary/floors/exceptions slots from guard-data `coverageFloors` |
| `templates/lint-tests-gate.oxlintrc.json.tmpl` | shared | `scripts/test-quality/lint-tests-gate.oxlintrc.json` | `SLOT_TEST_GLOB`, `SLOT_ASSERT_FUNCTION_NAME`, `SLOT_GENERATED_GLOB` |
| `templates/contract-tests/route-inventory.json.tmpl` | backend | `scripts/contract-tests/route-inventory.json` | `SLOT_ROUTE_ID`, `SLOT_ROUTE_METHOD`, `SLOT_ROUTE_PATH`, `SLOT_GUARD_ID`, expectation slots |
| `templates/contract-tests/route-guard.test.mjs.tmpl` | backend | `scripts/contract-tests/route-guard.test.mjs` | `SLOT_LISTER_MODULE`, `SLOT_INVENTORY_ENV`, `SLOT_ROUTE_INVENTORY` |

Placeholder rule: every `SLOT_` string in a template binds to a §13 slot or a §3 value source. Threshold numbers never appear as literals in templates. Numbers live in `guard-data.json` (§8). Template order follows the §4 ladder: stock config templates come first; the `oxlint-plugin/` templates are rung 3 and carry a LAST RESORT header.

## 4. Stock rule selection

Decision ladder (stock-first) — build on stock tooling first. A rule enters at the lowest rung that can express it. Move up a rung only when the rung below demonstrably cannot express the rule; the profile author records the failed rung test per rule in the inventory (§15).

| Rung | Mechanism | Use when |
| --- | --- | --- |
| 1. Stock + declarative config | oxlint built-in rules and categories, per-path overrides, `no-restricted-imports` pattern tables, formatter config | The check is per-file and decidable from the file plus config patterns |
| 2. Whole-repo/consistency script | A checker script reading the single-source `guard-data.json` | The check is impossible per-file: directory layout, import reachability across files, generated drift, counted baselines |
| 3. Custom AST rule (last resort) | oxlint `jsPlugin` adapter plus shared finder (§5) | A named gap remains after rungs 1–2: AST shape (call arguments, JSX structure, test-body shape) that config patterns and whole-repo scripts cannot decide soundly |

Rung test per rule: state the rule in one sentence, attempt rung 1 expression, record the exact missing capability when rung 1 fails, attempt rung 2, record the exact missing capability when rung 2 fails. Only then open rung 3.

Selection method:

1. Start from the template base config. Categories ship with `correctness: warn` as a starting posture; the target raises each adopted rule to `error` with `--max-warnings=0` in entrypoints, or records a reason for warn posture in the inventory (§15).
2. Adopt rules one row at a time. Each adopted row records: rule id, severity, reason, entrypoint scope.
3. Per-directory overrides carry layer rules (§6). One override per directory class. No blanket preset import.
4. The separate types config (§2) holds type-aware rules only. The separate ratchet config holds count-ratcheted warn rules only (§8).

Representative enabled set from the evidence repo config (`product/.oxlintrc.json`, read 2026-12-30) — adopt by decision, row by row:

| Rule | Posture in evidence repo | Reason class |
| --- | --- | --- |
| `typescript/no-explicit-any` | `error` | Type safety escape hatch |
| `unicorn/no-abusive-eslint-disable` | `error` | Suppression ban support (§9) |
| `eslint/no-warning-comments` with suppression terms listed | `error` | Warning-comment and suppression-term ban |
| `no-restricted-imports` per override | `error` | Layer and deep-relative import boundaries (§6) |
| Type-aware rules in `.oxlintrc.types.json` (floating promises, misused promises, throw-error shape) | `error` | Async and error-shape correctness |

Rule classes deliberately managed outside the base config: type-aware rules (types config), counted escape hatches (ratchet config, §8), test-file rules (a test config consumed by the test-quality gate runner, following the evidence shape `scripts/test-quality/lint-tests*.oxlintrc.json`).

Anti-patterns: enabling a whole preset category with no per-rule row; copying the evidence override list wholesale; a threshold number in prose (§8).

## 5. Custom rule mechanism

Custom AST rules are rung 3 (last resort) in the §4 ladder. Evidence shape: `product/.oxlintrc.json` carries boundary restrictions in config while `product/scripts/oxlint-plugin/` carries shape rules.

Per custom rule, the author records in the inventory (§15) a three-line justification stating why rungs 1–2 were insufficient:

1. Rung 1 result: the stock rule or config pattern attempted, and the exact capability it lacks.
2. Rung 2 result: the whole-repo script shape attempted, and the exact capability it lacks (for example: the decision needs call arguments or JSX structure inside one file, which a path/reachability script cannot see soundly).
3. Rung 3 acceptance: the named AST gap the custom rule closes.

A custom rule with no recorded rung 1–2 result is rejected at review. The plugin skeleton templates carry a LAST RESORT header for the same reason.

Mechanism:

- Host: oxlint `jsPlugins`. One plugin entry in the base config points at a local index module.
- Registration: one index module (`scripts/oxlint-plugin/index.mjs` in the target) imports every rule module and exports one rules map under a plugin meta name. The evidence index registers each rule once; a rule absent from the map does not exist.
- Adapter plus shared finder: each rule module is a thin adapter. Reusable per-file logic lives in shared finder modules; adapters stay small. Evidence: `product/scripts/oxlint-plugin/` adapters with `finders/` and `shared/` finder modules (see `product/scripts/README.md`, read 2026-12-30).
- Fix hint mandatory: structural rule messages append a fix hint from one hints module keyed by rule id. Evidence: `product/scripts/oxlint-plugin/fix-hints.mjs`; the hints test fails when a reported id has no hint.
- Test beside rule: every rule module ships a sibling `<rule>.test.mjs` using `RuleTester` from `oxlint/plugins-dev` with valid and invalid cases. Evidence: `product/scripts/oxlint-plugin/no-secret-equality.mjs` with `no-secret-equality.test.mjs`.
- Output contract: rule id in the `SLOT_PLUGIN_NAME/SLOT_RULE_ID` namespace, file and line from the linter, message naming the fix.

Authoring steps for one rule:

1. Write the finder logic or the inline visitor.
2. Write the adapter with `meta.type`, `meta.messages`, `create(context)`.
3. Add the hint line to the hints module.
4. Register the rule in the index module under the plugin namespace.
5. Write the beside-rule test. Valid cases include the closest legal pattern. Invalid cases include one case per branch of the finder.
6. Add the rule id to the base config with severity and to the inventory (§15).
7. Add a seed (§12) and a false-positive probe (§12).

Worked example in templates: `example-rule.mjs.tmpl` (secret-equality shape, generic names) with `example-rule.test.mjs.tmpl`.

## 6. Import/module boundaries

Layer model: the target declares layers as an ordered list in `scripts/guard-data.json` (key `layers`: id, path glob, may-import layer ids). Evidence shape: per-directory `no-restricted-imports` overrides in `product/.oxlintrc.json` plus consistency scripts for edges config cannot see (`product/scripts/consistency/registry/`).

Enforcement split:

| Edge kind | Mechanism |
| --- | --- |
| Forbidden package or deep relative import expressible as patterns | `no-restricted-imports` overrides in `.oxlintrc.json`, per directory class |
| Public-surface-only access (import through a module index/barrel only) | Custom rule (§5) reading the layer table from `guard-data.json`, or a consistency script in the full gate |
| Whole-repo reachability (transitive edges, cycle classes) | Consistency audit script in `check-full` (§7) |

Violation message format: linter message names the rule id and the fix (import through the public surface, depend downward only). Custom boundary rules take their hint from the hints module (§5).

Allowed/forbidden pair discipline: §12 seeds carry one forbidden deep-relative import and one forbidden cross-layer import; §12 probes carry one allowed downward import through the public surface.

Domain note: realm/audience layer names are §13 slots. The mechanism ships; the layer names come from the target owner.

## 7. Whole-repo mechanisms

| Mechanism | Tool shape | Command (target entrypoint) | Data key |
| --- | --- | --- | --- |
| Consistency audit (registry rules over all package targets) | Template runner `templates/scripts/consistency/check-consistency.mjs.tmpl`: reads the `consistency.rules` registry from guard-data, walks each target root, extracts import edges by regex scan (documented approximation in the template header; resolved-alias rules belong in rung 3). Finding format `path:line: consistency/<id>: wrong: fix`. Staged-path mode runs through lint-staged in `check-fast` | `node scripts/consistency/check-consistency.mjs --all` inside `check-full` | `guard-data.json` keys `consistency.rules`, `consistency.targets` |
| Backend structure audit | Template runner `templates/scripts/structure/check-backend-structure.mjs.tmpl`: required dirs/files, directory fan-out cap, forbidden exports per layer glob, relative-import cycle detection; shrink-only baseline with `--strict` posture | `node scripts/structure/check-backend-structure.mjs --strict` inside `check-full` | `guard-data.json` key `structure.backend` |
| Frontend structure audit | Template runner `templates/scripts/structure/check-frontend-structure.mjs.tmpl`: generic data-driven engine (feature shape, ui-closed catalog consumers, stylesheet token ledger, story-per-component presence). Rule ids live in guard-data as SLOT examples, not copied from any evidence repo catalogue | `node scripts/structure/check-frontend-structure.mjs --strict` inside `check-full` | `guard-data.json` keys `structure.frontend`, `frontend` |
| Schema/naming vocabulary | Template runner `templates/scripts/structure/check-schema-naming.mjs.tmpl`: vocabulary-file-driven checks (map-name derivation, reserved words, vocabulary membership, data patterns) over a light schema block parser; missing vocabulary file fails closed | `node scripts/structure/check-schema-naming.mjs` inside `check-full` | `guard-data.json` keys `schemaNaming.vocabulary`, `schemaNaming.schemaPath`, `schemaNaming.rules` |
| Generated drift | Regenerate into a temp tree, diff against the committed tree, fail on difference or untracked generated files. Wired in `check-full` as the labelled SLOT command stage (`SLOT_GENERATED_DRIFT_COMMAND` from `generated.regenerateCommand` data); the target provides the command per generator | SLOT stage inside `check-full` | `guard-data.json` keys `generated.dirs`, `generated.regenerateCommand` |
| Dead code (residue) | Template runner `templates/scripts/residue/check-residue.mjs.tmpl` plus `knip.json.tmpl` config: spawns the configured knip command, filters findings through the reasoned allowlist template (`residue-allowlist.json.tmpl`), fails stale allowlist entries, ratchets counted noise classes against a shrink-only baseline. Missing tool or unparseable output prints NOT CHECKED and exits nonzero | `node scripts/residue/check-residue.mjs --check-baseline --strict` inside `check-full` | `guard-data.json` keys `residue.knipCommand`, `residue.knipConfig`, `residue.allowlist`, `residue.baseline` |
| Duplication | jscpd over production sources via the ratchet template `--duplication` stage and the `.jscpd.json.tmpl` config (the evidence repo passes min-lines/min-tokens as CLI flags instead of a config file; the template carries the same knobs as config). Clone counts ratcheted per file | `node scripts/ratchet/check-ratchets.mjs --duplication` inside `check-full` | `guard-data.json` keys `duplication.minLines`, `duplication.minTokens`, `duplication.command`, `duplication.baseline` |
| Security advisories | Template runner `templates/scripts/security/check-lockfile-advisories.mjs.tmpl`: parses the lockfile packages section, queries the configured advisory endpoint in batches, fails at or above the data severity threshold, honours ignore entries with reason/expiry (expired entries fail). Deliberate difference from the evidence repo: offline or endpoint failure prints `ADVISORY NOT CHECKED` and exits nonzero here; the evidence runner warns and passes offline, and this profile forbids that posture | `node scripts/security/check-lockfile-advisories.mjs` inside `check-full` | `guard-data.json` keys `advisories.lockfile`, `advisories.endpoint`, `advisories.threshold`, `advisories.ignoreFile` |

Evidence: `product/scripts/README.md` (read 2026-12-30) maps each mechanism to its directory and command: `consistency/`, `structure/`, `residue/` with `knip.json` configs, baseline and allowlist files under `scripts/baselines/`.

Staged versus whole-tree discipline: `check-fast` runs per-file mechanisms on staged paths and whole-repo mechanisms only where the mechanism is cheap and deterministic on staged scope. `check-full` runs every mechanism whole-tree. The staged/whole-tree line is recorded per mechanism in the inventory (§15).

## 8. Size/coverage ratchets

Single-source thresholds: `scripts/guard-data.json` in the target (template `guard-data.json.tmpl`). Evidence shape: `product/scripts/shared/size/size-thresholds.json` (read 2026-12-30) holds per-target `complexity`, `maxParams`, `maxDepth`, `maxImports`, `fileLinesHard` keys.

Example starting points seen in evidence repos — project decides. These numbers are observations from `product/scripts/shared/size/size-thresholds.json`, not mandates: complexity 15, maxParams 6, maxDepth 4, maxImports 25, file lines hard cap 500. A target records its own chosen numbers in `guard-data.json` and cites keys, never digits, in prose.

Mechanisms:

- Metrics gate on staged files (`templates/scripts/size/lint-metrics.mjs.tmpl`): the runner lists staged sources via `git diff --cached`, measures each file, and fails only when a metric exceeds its guard-data threshold **and** exceeds the same metric at HEAD for that path — new or grown violations block the commit, pre-existing over-threshold debt stays owned by the baselines below. A file absent at HEAD compares against empty metrics, so a new over-threshold file blocks. Evidence shape: `product/scripts/size/lint-metrics.mjs --staged`, run first in the evidence pre-commit chain.
- Baseline ratchets: per-target, per-metric baseline JSON under `scripts/baselines/size/`; counts may only shrink. Update command rewrites a baseline only downward and refuses growth (evidence: `check-size-baselines.mjs --update-baseline` contract in `product/scripts/baselines/README.md`).
- Escape-hatch ratchet: a warn config (`.oxlintrc.ratchet.json`) measures counted escape hatches per file (double assertion, non-null assertion class rules); a ratchet runner compares counts to `scripts/baselines/ratchet/` baselines and fails on growth in either direction until the shrink update runs. Evidence: `product/scripts/ratchet/check-ratchets.mjs` (read 2026-12-30).
- Duplication ratchet: jscpd clone counts per file against a baseline; update lowers only. Evidence: `check-ratchets.mjs --duplication`.
- Coverage floors: per-module line-coverage floors in `scripts/baselines/coverage/coverage-floors.json` with a default floor key; a checker fails below-floor modules and expired exceptions (§9). Evidence: `product/scripts/test-quality/check-coverage-floors.mjs` (read 2026-12-30). Example starting point seen in the evidence repo — project decides: default floor 85, module floors in the 85–98 band. New package rule: a package without a floor entry inherits `defaultFloor` and fails closed until the owner sets a module value.

Update discipline: baseline update commands refuse growth and refuse new entry kinds beyond the policy keys in `guard-data.json`. Hand edits to baseline files never pass a gate: the checker recomputes counts.

## 9. Exemptions

Suppression ban: template base config enables `unicorn/no-abusive-eslint-disable` at `error` and `eslint/no-warning-comments` with suppression terms listed (evidence posture in `product/.oxlintrc.json`, read 2026-12-30). Generated application code carries no disable comment. The post-edit hook message states the ban in its failure text (evidence: `product/scripts/tools/lint-edited-file.mjs`).

Registry (sole escape path): `scripts/baselines/exemptions.json` (template `exemptions.json.tmpl`). Entry fields:

| Field | Requirement |
| --- | --- |
| `rule` | Exact rule id |
| `path` | Exact file or narrow glob |
| `reason` | One sentence naming the constraint |
| `owner` | Person or team |
| `expiry` | Review date; an expired entry fails the checker |

Coverage exceptions follow the same shape with `reviewDate` and fail after the date (evidence: `product/scripts/baselines/coverage/coverage-exceptions.json`, read 2026-12-30). Residue allowlist entries carry a key and a reason per kept item, read through one loader that fails on unknown keys, duplicates, and blank reasons (evidence: `product/scripts/baselines/residue/residue-allowlist.json` + `residue-allowlist.mjs` contract in `product/scripts/baselines/README.md`).

Commands and failures:

- List: `node scripts/tools/list-exemptions.mjs` prints every entry sorted by rule and path.
- Expired entry: `check-full` fails.
- Stale entry (no matching finding): `check-full` fails; the residue shape treats a solved entry as a finding of its own class.
- Missing reason or owner: registry loader fails in both fast and full gates.

## 10. Enforcement wiring

Entrypoints (target names fixed by contract) and evidence mapping:

| Contract entrypoint | Target implementation | Evidence-repo equivalent |
| --- | --- | --- |
| `lint-edited-file` | `node scripts/tools/lint-edited-file.mjs` — reads hook JSON on stdin, lints the one edited file (base config, plus type-aware config for source files), exit 2 on findings, output capped at a `guard-data.json` line key | `product/scripts/tools/lint-edited-file.mjs`, wired in `product/.claude/settings.json` PostToolUse on `Edit|Write|MultiEdit` |
| `check-fast` | `node scripts/tools/check-fast.mjs` — formatter check, base lint, metrics on staged scope, lint-staged (consistency on staged paths, per-project `tsc` for touched packages) | Husky pre-commit chain in `product/.husky/pre-commit`: metrics → `pnpm format` → `pnpm lint` → `pnpm exec lint-staged`, with `.lintstagedrc.js` project mapping |
| `check-full` | `node scripts/tools/check-full.mjs` — fail-fast stages in template order: formatter check, base lint, type-aware lint, lint-tests gate, consistency audit, backend + frontend structure audits, schema-naming, size baselines, escape-hatch ratchet, duplication ratchet, residue, advisories, coverage floors, generated drift (SLOT command), schema/OpenAPI gate (SLOT command), guard tests (`node --test` over the guard-test glob), contract tests, per-project typecheck. Every `scripts/...` path in the template ships as a template under `templates/scripts/` (typecheck maps from `templates/typecheck.mjs.tmpl`) | `pnpm lint` plus `pnpm lint:residue` plus `pnpm lint:advisories` in `product/package.json`, run whole-tree at pre-push |

Wiring rules:

- Git hooks call entrypoints by name. Pre-commit calls `check-fast`. Pre-push calls `check-full`. Husky or native hooks both satisfy the wiring; the hook file content is the entrypoint call plus `set -e` discipline.
- Agent post-edit hook: harness PostToolUse-style hook receives stdin JSON with the edited file path under a tool-input key (evidence shape: `tool_input.file_path` in `product/scripts/tools/lint-edited-file.mjs`). On findings: stderr text, exit 2, lines capped (evidence cap constant 30 in the evidence script; target stores its cap in `guard-data.json`). On a non-linted path: exit 0.
- Typecheck staging discipline: lint-staged maps a touched package directory to its named `tsc` projects so a contracts-only change typechecks every consumer project. Evidence: `TYPECHECK_PROJECTS` table in `product/.lintstagedrc.js` and the bounded-concurrency runner `product/scripts/tools/typecheck.mjs`.
- CI: ask the provider at discover time. Default none installs no CI file and leaves pre-push as the top gate. A selected provider installs the matching optional template; the CI step runs `check-full` and nothing else. Evidence repos carry no CI config in tree (checked 2026-12-30: no `.github/`, no `.gitlab-ci.yml` under `product/`); hook-only enforcement without CI is a named §14 limit, not a silent pass.
- Speed budgets and hook placement: guard-data `speedBudgets` slots (`editLoopMs`, `commitMs`, `pushMs`, optional `perStageMs`) are project-decided starting points. `check-fast` (commit path) runs only staged-scope stages by default — `lint-metrics --staged` plus lint-staged (format/lint/typecheck on staged files) — prints per-stage durations, and fails when a stage or the total exceeds its commit budget. `check-full` (push path) prints durations and warns over the push budget. Whole-repo stages (consistency, structure, residue, advisories, coverage) stay push-side unless the target measures one inside the commit budget and records it in the §10 stage table (stage | scope | placement | budget | measured). A slow commit hook is a halt condition: narrow scope or move placement in the same build.
- No silent skip: a missing node/toolchain binary, an offline advisory source, or a missing sibling package fails the running gate with a named cause. Advisory posture example: the evidence runner warns and passes offline; this profile forbids that posture for the target — offline advisory failure is a blocked result recorded in the inventory until the owner selects a mirror or an explicit accepted-risk entry in §9.

## 11. Self-tests of guards

- Location rule: test beside rule (`<rule>.test.mjs` next to `<rule>.mjs`), following the evidence layout in `product/scripts/oxlint-plugin/`.
- Runner: `node --test "scripts/**/*.test.mjs"` (evidence script name `test:scripts` in `product/package.json`).
- Coverage per mechanism: custom rule tests (§5), hints completeness test (every reported structural id has a hint), boundary checker cases, baseline shrink-only refusal, registry loader failures (unknown key, stale entry, expired entry), coverage floor checker below-floor and expired-exception cases, lint-edited-file stdin parsing and cap behaviour.
- Guard tests run inside `check-full`. A mechanism with no test and no seed does not ship.
- Behavior/contract-test gate: `templates/contract-tests/route-guard.test.mjs.tmpl` runs inside `check-full` after the guard tests. It loads the declared route inventory (`route-inventory.json.tmpl`: method, path, expected guards, expectation rows) and the registered routes through a target-provided lister module (`SLOT_LISTER_MODULE`), then asserts inventory equality, per-route guard declaration, and expectation completeness. Domain-invariant expectations (audit recording, masking, approval/financial-lock style behaviours per route) stay as SLOT data rows in the inventory (`expectations: [{kind, detail}]`); the skeleton asserts their presence and shape, while each target wires its own invariant checks behind its lister. A route in code but absent from the inventory, or in the inventory but unregistered, fails the gate.

## 12. Seed verification recipe

Table lives in `seeds/README.md` in this profile. Recipe:

1. Clean-tree pass: run `check-fast` and `check-full` on the target tree with seeds absent. Both exit 0 (registered exemptions report by rule and path).
2. Per-seed fail: copy one seed into the matching source path class, run the seed command from the seeds table, confirm non-zero exit or the expected finding signature, revert the copy. Seed removal is part of this step: the copy leaves the tree and no seed stays in application scope.
3. False-positive probes: add each probe file, run its entrypoint, confirm exit 0.
4. Post-edit hook test: run `lint-edited-file` with a sample stdin JSON record naming a violating file; confirm exit 2 and capped output. Repeat on the clean probe; confirm exit 0.
5. Entrypoint dry run: invoke all three entrypoints by name on the clean tree.
6. Timing row: time the commit path (`check-fast`) and push path (`check-full`) on the clean tree (cold run; stage-internal timers print per-stage ms, or `/usr/bin/time -p` around the entrypoint). Record durations next to the `speedBudgets` values in the §10 stage table. Commit path over budget halts until placement or scope changes and the timing passes.

Seed classes shipped in `seeds/`: stock lint, type-aware gate, custom rule, boundary, size, suppression, test-quality. Probe classes: clean allowed import, clean test with assertion, clean secret-safe comparison.

## 13. Domain slots

| Slot | Value type | Owner in target | Consuming mechanism |
| --- | --- | --- | --- |
| `SLOT_PLUGIN_NAME` | Plugin namespace string | Target tech lead | §5 registration, base config `jsPlugins` |
| `SLOT_PLUGIN_PATH` | Relative path to plugin index | Target tech lead | `.oxlintrc.json.tmpl`, ratchet config |
| `SLOT_LAYER_GLOB` / `SLOT_DESTINATION` | Layer path globs and allowed destinations | Target architect | §6 overrides, `guard-data.json` `layers` |
| `SLOT_FORBIDDEN_IMPORT` | Package name or glob pattern | Target architect | §6 `no-restricted-imports` |
| `SLOT_ALLOWED_THROW_TYPE` | Error type name for the throw-shape rule | Target tech lead | Types config `typescript/only-throw-error` allow list |
| `SLOT_SRC_ROOTS` | Source roots for whole-tree lint | Target tech lead | `check-full`, types config scope |
| `SLOT_TSC_PROJECT_*` | Project names, dirs, config file names | Target tech lead | `typecheck.mjs.tmpl`, lint-staged mapping |
| `SLOT_MODULE_PATH` | Coverage module grouping paths | Target tech lead | `coverage-floors.json.tmpl` |
| `SLOT_IGNORE_PATTERN` / `SLOT_GENERATED_GLOB` | Formatter ignore globs | Target tech lead | `.oxfmtrc.json.tmpl` |
| `SLOT_MAX_OUTPUT_LINES` | Integer cap for hook output | Target tech lead | `lint-edited-file.mjs.tmpl` |
| Audience/realm names | Layer ids per audience | Target domain owner | §6 layer table in `guard-data.json` |
| Audit API name | Function/module name | Target domain owner | §5 example-shaped custom rule or §6 pattern ban |
| Error type and writer names | Type and function names | Target domain owner | Types config allow list, §5 rules |
| Clock API name | Module name | Target domain owner | §5 custom rule banning direct date construction |
| Naming vocabulary terms | Approved term list | Target domain owner | §7 vocabulary file |
| `SLOT_TOKENS_FILE` / `SLOT_UI_CATALOG` / `SLOT_I18N_CATALOG` | Stylesheet token ledger path, ui export catalog path, i18n catalog paths | Target tech lead | §7 frontend structure checker, `frontend` data section |
| `SLOT_VOCABULARY_PATH` / `SLOT_SCHEMA_PATH` | Schema vocabulary file and schema source path | Target tech lead | §7 schema-naming checker (`schemaNaming` data) |
| `SLOT_LOCKFILE` / `SLOT_ADVISORY_ENDPOINT` / `SLOT_SEVERITY_THRESHOLD` | Lockfile path, advisory endpoint, severity floor | Target tech lead | §7 advisory runner (`advisories` data) |
| `SLOT_COVERAGE_SUMMARY` / `SLOT_COVERAGE_FLOORS_FILE` / `SLOT_COVERAGE_EXCEPTIONS_FILE` | Coverage summary JSON, floors file, exceptions file | Target tech lead | §8 coverage floor checker (`coverageFloors` data) |
| `SLOT_LISTER_MODULE` / `SLOT_ROUTE_INVENTORY` | Route lister module path and route inventory JSON path | Target tech lead | §11 contract-test gate (`contractTests` data) |

Template-local placeholders (bound at install time by the target tech lead): threshold keys `SLOT_COMPLEXITY_MAX`, `SLOT_PARAMS_MAX`, `SLOT_DEPTH_MAX`, `SLOT_IMPORTS_MAX`, `SLOT_FILE_LINES_MAX`, `SLOT_MIN_LINES`, `SLOT_MIN_TOKENS`, `SLOT_DEFAULT_FLOOR`, `SLOT_MODULE_FLOOR`; data keys `SLOT_CONSISTENCY_RULE_ID`, `SLOT_AREA_NAME`, `SLOT_VOCABULARY_PATH`, `SLOT_REGENERATE_COMMAND`, `SLOT_KNIP_CONFIG`, `SLOT_GENERATED_DIR`, `SLOT_LAYER_ID`, `SLOT_ALLOWED_LAYER_ID`, `SLOT_SRC_ROOT`, `SLOT_TARGET_NAME`, `SLOT_NODE_VERSION`; registry fields `SLOT_EXEMPT_PATH`, `SLOT_REASON_ONE_SENTENCE`, `SLOT_OWNER`, `SLOT_REVIEW_DATE`; plugin example values `SLOT_SECRET_NAME_PATTERN`, `SLOT_FIX_HINT_TEXT`, `SLOT_CONSTANT_TIME_COMPARE_CALL`. Seed fixture identifiers (`SLOT_SEED_SUITE`, `SLOT_SEED_CASE_WITHOUT_ASSERTION`, `SLOT_PROBE_SUITE`, `SLOT_PROBE_CASE_WITH_ASSERTION`, `SLOT_FORBIDDEN_HELPER`, `SLOT_FORBIDDEN_LAYER`, `SLOT_ALLOWED_HELPER`, `SLOT_ALLOWED_SIBLING`, `SLOT_UI_PRIMITIVE`, `SLOT_UI_CATALOG_PATH`, `SLOT_SEED_WRONG_MAP_NAME`, `SLOT_STALE_RULE_ID`, `SLOT_PATH_THAT_DOES_NOT_EXIST`) are inert example labels inside fixtures; they carry no domain value and may stay literal in the copied seed. Script-stage placeholders (templates/scripts/, contract-tests/, lint-tests gate): consistency `SLOT_TARGET_ID`, `SLOT_TARGET_ROOT`, `SLOT_SPECIFIER_PATTERN`, `SLOT_DEEP_RELATIVE_RULE_ID`, `SLOT_MAX_UP`, `SLOT_FIX_TEXT`, `SLOT_EXCLUDE_GLOB`; backend structure `SLOT_BACKEND_ROOT`, `SLOT_REQUIRED_DIR`, `SLOT_REQUIRED_FILE`, `SLOT_DIR_FANOUT_MAX`, `SLOT_FORBIDDEN_EXPORT_RULE_ID`, `SLOT_EXPORT_PATTERN`, `SLOT_CYCLE_CHECK`, `SLOT_BACKEND_STRUCTURE_BASELINE`; frontend structure `SLOT_FRONTEND_ROOT`, `SLOT_FEATURE_ROOT`, `SLOT_REQUIRED_FEATURE_FILE`, `SLOT_ALLOWED_CONSUMER_GLOB`, `SLOT_FORBIDDEN_TOKEN_PATTERN`, `SLOT_STYLESHEET_GLOB`, `SLOT_STORY_GLOB`, `SLOT_COMPONENT_GLOB`, `SLOT_REQUIRE_STORY`, `SLOT_FRONTEND_STRUCTURE_BASELINE`; schema naming `SLOT_SCHEMA_RULE_ID`, `SLOT_SCHEMA_VOCAB_RULE_ID`, `SLOT_RESERVED_WORD`, `SLOT_GLOSSARY_WORD`, `SLOT_SCHEMA_NAMING_BASELINE`; size `SLOT_SIZE_BASELINES_DIR`, `SLOT_STAGED_SOURCE_PATTERN`; ratchet `SLOT_RATCHET_PATTERN_ID`, `SLOT_RATCHET_REGEX`, `SLOT_RATCHET_BASELINE`, `SLOT_DUPLICATION_BASELINE`; residue `SLOT_KNIP_COMMAND`, `SLOT_JSCPD_COMMAND`, `SLOT_JSCPD_CONFIG`, `SLOT_RESIDUE_ALLOWLIST`, `SLOT_RESIDUE_BASELINE`, `SLOT_UNKNOWN_FILE`; advisories `SLOT_ADVISORY_IGNORE_FILE`; coverage `SLOT_COVERAGE_GROUP_DEPTH`; gates `SLOT_SCHEMA_GATE_COMMAND`, `SLOT_GUARD_TEST_GLOB`; contract tests `SLOT_EXPECTATION_KIND`, `SLOT_EXPECTATION_DETAIL`; speed budgets `SLOT_SPEED_EDIT_LOOP_MS`, `SLOT_SPEED_COMMIT_MS`, `SLOT_SPEED_PUSH_MS`, `SLOT_STAGE_NAME`, `SLOT_STAGE_BUDGET_MS` (project-measured numbers, §10).

Excluded example values — never copied as defaults: evidence-repo layer and realm names, evidence module names in coverage floors, evidence error-type names in the types config, evidence baseline counts, evidence advisory-ignore ids. Mechanism shapes only.

## 14. Known limits

| Limit | Affected mechanism | Behaviour |
| --- | --- | --- |
| Indirection bypass: a forbidden call reached through a wrapper, re-export, or dynamic import evades pattern-based boundary and custom rules that match direct syntax | §6 boundaries, §5 custom rules | Label `partial` in the inventory for the affected rule; whole-repo consistency audit (§7) is the compensating layer, labelled partial for the same reason |
| Alias and re-export chains hide the originating package from per-file import rules | §6 | `partial`; `check-full` consistency audit reports reachability where computable |
| Generated files excluded from formatter and some linters by glob | §7 generated drift | Drift gate covers tracked generated dirs; an excluded hand-written file in a generated glob escapes format check — label `partial` |
| Hook-only enforcement when no CI provider is selected: `--no-verify` bypasses local hooks | §10 | Named limit. Pre-push `check-full` remains the top gate; CI adoption removes the limit |
| Offline advisory lookup unavailable | §10 advisories | Gate fails blocked with a named cause; never a silent pass |
| Shallow clone or missing sibling package breaks whole-repo reachability and coverage grouping | §7, §8 | Gate fails with a named missing input; never a silent skip |
| Staged-scope fast gate reads the working tree for staged files in some evidence-shaped setups | §10 `check-fast` | Record the staged/whole-tree posture per mechanism in the inventory (§15) |
| Type-aware lint cost scales with project size | §4 types config | Scope types config to source roots; full-tree cost belongs to `check-full` |

### Named bypasses

Each bypass below is a concrete shape that passes the named rule. Every row carries status `partial` in the inventory for the named rule.

- `json-parse-validated` — partial: the checked-result heuristic recognises validation through a guard, schema parse, or typed variable in the same file; a value validated inside a helper function, or assigned through a struct/object member the finder does not trace, passes without a finding.
- `portal-request-scope-field` — partial: a scope-shaped key held in a variable, map key computed at runtime, or a helper called without the request object evades the schema-slot scan that looks for literal keys on request schemas.
- `no-secret-equality` — partial: recognition is by operand name; a secret renamed to a neutral identifier, or compared after assignment to an innocuous variable, passes. The fix hint still names the constant-time comparison for recognised shapes.
- `contract-schema-parse` — partial: satisfaction is file-level (a matching parse plus a 4xx assertion somewhere in the spec file); the finding does not bind the assertion to the specific response under test.
- `no-raw-date-handling` — partial: date text produced by a helper or read through a struct member (`value.date`, formatted strings passed between functions) evades the five direct syntax shapes the rule recognises.
- `test-control-flow-loop` — partial: an assertion helper under a different name than the recognised shapes breaks the same-file helper tracing, so a loop or branch through that helper passes.
- `test-size-ceiling` / `test-body-unparsed` — partial: a test body the scanner cannot parse is reported by `test-body-unparsed` as its own finding class, but no size number is measured for it; unparseable bodies are visible, never silently sized as zero.
- Residue classes `D1`/`D3`/`D6`/`D8` and duplicate-helper detection — partial: each class is tool-shaped (knip export classes, route-table reachability, drift text comparison, duplicate-helper name+body hashing); inputs outside the tool's model (re-exports through barrels, dynamically registered routes/jobs, renamed helpers with equal bodies under different names) produce no finding for that class.

Partial honesty rule: every limit row above names its rule or mechanism in the inventory with status `partial`. A rule with a limit row never carries status `enforced` without qualification.

## 15. Docs generated for target project

Generated doc: `docs/lint-rule-inventory.md` in the target project. Evidence shape: `product/scripts/README.md` § Rule inventory with Now/Target columns (read 2026-12-30).

Columns: rule id | class (taxonomy §) | enforced-by (tool and config/script path) | entrypoint (edit-loop, fast, full) | status.

Status labels:

| Label | Definition |
| --- | --- |
| `enforced` | A gate fails on violation, proven by a §12 seed |
| `partial` | Enforcement exists with a named gap from §14 |
| `prose-only` | Guidance text only; no gate |
| `not-applicable` | Mechanism has no target in this project |
| `deferred` | Adopted later with a trigger named in the doc |

Deferred rows with triggers (explicit disposition, never silent omission):

| Rule intent | Status | Trigger data needed |
| --- | --- | --- |
| Residue orphan-jobs class (D9: job definitions nothing registers or runs) | `deferred` | A job/route registry source the residue runner can diff against (job definition sites plus registration sites in guard-data); when both lists exist as data, the class joins §7 as a registry-diff check |
| Unique-index-columns schema rule (unique index declarations carry the declared columns) | `deferred` | Schema source with index declarations parsed by the §7 schema checker data extension (`schemaNaming` rules gain an index kind); trigger is a schema file in the target that declares indexes |

Generation method: hand-written table maintained with each rule change, plus a drift check in `check-full` when a generator exists. A script rule graduates to a linter rule only when the linter rule reports every finding the script reported (evidence rule in `product/scripts/README.md`); the inventory row records the graduation with both tool names.
