# TypeScript Profile

Executable guidance for a TypeScript guard-lint system built with an oxlint-family toolchain.
Evidence repos: `product/` (TypeScript) for every mechanism shape in this profile. Paths in §2 name the files read on 2026-12-30. The 0.3.0 batch cross-checked toolchain additions against upstream documentation (oxc type-aware backend, dependency-cruiser, gitleaks, publint/arethetypeswrong, sherif) and added them as §2 rows, §6–§7 mechanisms, and guard-data flags; mechanism shapes still derive from the evidence repos.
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

- `shared` — runs for every target: formatter, oxlint base/type-aware/ratchet configs, custom plugin mechanism, size thresholds + baselines + staged metrics, escape-hatch ratchet, residue, advisories, coverage floors, lint-tests gate (tests are shared), secret scanning, resolved dependency-graph audit, hooks and edit-loop, docs inventory. Flag-gated shared stages (publishing correctness, monorepo version consistency, type-coverage ratchet, docs lint) run in `check-full` only when the matching §13 flag in guard-data is enabled; disabled, they print a SKIP line naming the flag.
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
| Type-aware lint | oxlint `--type-aware` with a separate types config (backend `tsgolint` v7 or its successor `tsrs`; the inventory records which backend the pinned oxlint ships, §4) | Same oxlint pin; config `.oxlintrc.types.json` | `oxlint --type-aware --max-warnings=0 -c .oxlintrc.types.json --disable-nested-config <src roots>` | Manual fix per finding |
| Resolved dependency graph | dependency-cruiser (`depcruise`) reading the layer table from `guard-data.json` | Exact version range in `devDependencies`; config `.dependency-cruiser.cjs` generated from guard-data layers | `pnpm exec depcruise --config .dependency-cruiser.cjs <src roots>` inside `check-full` | Fix the import edge (depend downward, through the public surface) |
| Secret scanning | gitleaks | Binary pinned by the target toolchain; config `.gitleaks.toml` | `gitleaks protect --staged --redact` in `check-fast`; `gitleaks detect --redact --source .` in `check-full` | Remove the credential, rotate it if it was ever real, record any allowlist path in the §9 registry |
| Typecheck gate | `tsc` per named project | TypeScript version in `devDependencies`; project list in one runner script | `node scripts/tools/typecheck.mjs <project>...` | Manual fix per finding |
| Custom rules | oxlint `jsPlugins` | Local plugin directory committed in the target repo | Via `.oxlintrc.json` `jsPlugins` entry | Each rule message carries a fix hint |
| Guard tests | `node --test` (Node test runner) | Node version from the target runtime pin | `node --test "scripts/**/*.test.mjs"` | Manual fix per finding |
| App tests + test cost | Target runner (Vitest, Jest, or `node:test`) via the `tests` SLOT stage; DOM environment is node by default, opted into per file (docblock pragma) or per project (runner projects by filename suffix) | Runner pinned in `devDependencies`; environment routing recorded in guard-data `testCost` | `node scripts/test-quality/check-test-cost.mjs` in `check-full` (§7, §11) | Rename the file to the node suffix or drop the DOM pragma when the audit fires |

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
| oxlint type-aware lint reaching stability on the `tsgolint` backend (rule coverage close to typescript-eslint) and the successor `tsrs` backend | oxc project announcements (web lookup, 0.3.0 batch) | 2026-12-30 |
| dependency-cruiser resolved-graph rules (alias resolution, `no-circular`, layer rules from data) | dependency-cruiser documentation (web lookup, 0.3.0 batch) | 2026-12-30 |
| gitleaks default rulesets and staged/committed scan modes | gitleaks documentation (web lookup, 0.3.0 batch) | 2026-12-30 |
| publint plus arethetypeswrong as complementary package-correctness checks | publint documentation recommending both tools (web lookup, 0.3.0 batch) | 2026-12-30 |
| sherif monorepo checks (multiple dependency versions, root conventions) and syncpack rule groups as the exception-friendly alternative | Upstream READMEs (web lookup, 0.3.0 batch) | 2026-12-30 |

Explicit statement: mechanism claims in this profile rest on the workspace files in the table above, read on 2026-12-30. The 0.3.0 additions rest on the upstream documentation rows in the same log (web lookup, 2026-12-30); no tool was installed for either batch. A target project re-verifies versions against current tool documentation at adoption time and records the result in its own inventory doc (§15).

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
| `templates/.dependency-cruiser.cjs.tmpl` | shared | `.dependency-cruiser.cjs` | No embedded values: layer rules generated from `guard-data.json` `layers` (§6) |
| `templates/.gitleaks.toml.tmpl` | shared | `.gitleaks.toml` | `SLOT_GITLEAKS_ALLOWLIST_PATH` |
| `templates/.typos.toml.tmpl` | shared | OPTIONAL `typos.toml` (docs-lint slot, §7) | `SLOT_TYPOS_EXCLUDE_GLOB` |
| `templates/hooks/commit-msg.tmpl` | shared | OPTIONAL `.husky/commit-msg` | Calls commitlint; installs only when the target selects Conventional Commits (§10) |
| `templates/hooks/pre-commit.tmpl` | shared | `.husky/pre-commit` | Calls `check-fast` |
| `templates/hooks/pre-push.tmpl` | shared | `.husky/pre-push` | Calls `check-full` |
| `templates/ai/AGENTS.md.tmpl` | shared | `AGENTS.md` (managed block; canonical home per [ai-workflow.md](../../references/ai-workflow.md)) | `SLOT_AI_DATA_FILE`, `SLOT_AI_INVENTORY_PATH`, `SLOT_AI_LAYER_SUMMARY`, `SLOT_AI_FORBIDDEN_SUMMARY`, `SLOT_AI_TEST_COMMAND` |
| `templates/ci/github-check.yml.tmpl` | shared | OPTIONAL `.github/workflows/check.yml` | Calls `check-full`; installs only when the owner selects GitHub. Slots: `SLOT_CHECKOUT_SHA`, `SLOT_PNPM_SETUP_SHA`, `SLOT_SETUP_NODE_SHA`, `SLOT_SETUP_PYTHON_SHA`, `SLOT_PYTHON_VERSION`, `SLOT_ZIZMOR_VERSION`, `SLOT_ACTIONLINT_VERSION` (workflow-guard job, §10) |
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
| `templates/lint-tests-gate.oxlintrc.json.tmpl` | shared | `scripts/test-quality/lint-tests-gate.oxlintrc.json` | `SLOT_TEST_GLOB`, `SLOT_ASSERT_FUNCTION_NAME`, `SLOT_GENERATED_GLOB`, `SLOT_TEST_MAX_NESTED` |
| `templates/scripts/test-quality/check-test-cost.mjs.tmpl` | shared | `scripts/test-quality/check-test-cost.mjs` | DOM-environment necessity, shared-worker isolation, tautological expects, waitForTimeout sleeps (§11); data from guard-data `testCost` |
| `templates/scripts/performance/check-query-patterns.mjs.tmpl` | shared | `scripts/performance/check-query-patterns.mjs` | Query-in-loop audit (§7); call names from guard-data `performance.queryCallNames` |
| `templates/scripts/test-quality/query-fingerprint.mjs.tmpl` | shared | `scripts/test-quality/query-fingerprint.mjs` | Fingerprint scan module + CLI (§11): normalize/group/baseline logic and the Prisma capture helper |
| `templates/scripts/test-quality/query-fingerprint.test.mjs.tmpl` | shared | `scripts/test-quality/query-fingerprint.test.mjs` | Beside-rule `node --test` cases for the fingerprint module |
| `templates/scripts/baselines/performance/query-fingerprints.json.tmpl` | shared | `scripts/baselines/performance/query-fingerprints.json` (path slot in guard-data) | `SLOT_FINGERPRINT_CALLER`, `SLOT_FINGERPRINT_SQL`, `SLOT_FINGERPRINT_MAX` |
| `templates/contract-tests/route-inventory.json.tmpl` | backend | `scripts/contract-tests/route-inventory.json` | `SLOT_ROUTE_ID`, `SLOT_ROUTE_METHOD`, `SLOT_ROUTE_PATH`, `SLOT_GUARD_ID`, expectation slots |
| `templates/contract-tests/route-guard.test.mjs.tmpl` | backend | `scripts/contract-tests/route-guard.test.mjs` | `SLOT_LISTER_MODULE`, `SLOT_INVENTORY_ENV`, `SLOT_ROUTE_INVENTORY` |

Placeholder rule: every `SLOT_` string in a template binds to a §13 slot or a §3 value source. Threshold numbers never appear as literals in templates. Numbers live in `guard-data.json` (§8). Template order follows the §4 ladder: stock config templates come first; the `oxlint-plugin/` templates are rung 3 and carry a LAST RESORT header.

## 4. Stock rule selection

Decision ladder (stock-first) — build on stock tooling first. A rule enters at the lowest rung that can express it. Move up a rung only when the rung below demonstrably cannot express the rule; the profile author records the failed rung test per rule in the inventory (§15).

| Rung | Mechanism | Use when |
| --- | --- | --- |
| 1. Stock + declarative config | oxlint built-in rules and categories, per-path overrides, `no-restricted-imports` pattern tables, formatter config | The check is per-file and decidable from the file plus config patterns |
| 2. Whole-repo/consistency script | A checker script reading the single-source `guard-data.json` | The check is impossible per-file: directory layout, import reachability across files, generated drift, counted baselines |
| 2.5 Declarative pattern rules | ast-grep (`sg`) YAML rules over the tree-sitter concrete syntax tree, with `sg test` fixtures beside each rule | The rule is a shallow source pattern in TypeScript or in non-TypeScript files of a multi-language target, and no type information is needed. For TypeScript files needing types, `jsPlugins` (rung 3) stays preferred because ast-grep has no type information |
| 3. Custom AST rule (last resort) | oxlint `jsPlugin` adapter plus shared finder (§5) | A named gap remains after rungs 1–2: AST shape (call arguments, JSX structure, test-body shape) that config patterns and whole-repo scripts cannot decide soundly |

Rung test per rule: state the rule in one sentence, attempt rung 1 expression, record the exact missing capability when rung 1 fails, attempt rung 2, record the exact missing capability when rung 2 fails. Only then open rung 3.

Selection method:

1. Start from the template base config. Categories ship with `correctness: warn` as a starting posture; the target raises each adopted rule to `error` with `--max-warnings=0` in entrypoints, or records a reason for warn posture in the inventory (§15).
2. Adopt rules one row at a time. Each adopted row records: rule id, severity, reason, entrypoint scope.
3. Per-directory overrides carry layer rules (§6). One override per directory class. No blanket preset import.
4. The separate types config (§2) holds type-aware rules only. The separate ratchet config holds count-ratcheted warn rules only (§8).
5. Record which type-aware backend the pinned oxlint ships (`tsgolint` or a successor) in the inventory; type-aware rule coverage differs by backend, so the adopted rule list is re-checked against the installed backend at adoption, never assumed from upstream announcements.
6. Optional flag-gated stages (§7) are selected at discover time and recorded as guard-data flags with their commands as slots: publishing correctness, monorepo version consistency, type-coverage ratchet, docs lint. A disabled flag prints a SKIP line in `check-full`; an enabled flag with a missing tool fails the stage with a named cause.

Representative enabled set from the evidence repo config (`product/.oxlintrc.json`, read 2026-12-30) — adopt by decision, row by row:

| Rule | Posture in evidence repo | Reason class |
| --- | --- | --- |
| `typescript/no-explicit-any` | `error` | Type safety escape hatch |
| `unicorn/no-abusive-eslint-disable` | `error` | Suppression ban support (§9) |
| `eslint/no-warning-comments` with suppression terms listed | `error` | Warning-comment and suppression-term ban |
| `no-restricted-imports` per override | `error` | Layer and deep-relative import boundaries (§6) |
| Type-aware rules in `.oxlintrc.types.json` (floating promises, misused promises, throw-error shape) | `error` | Async and error-shape correctness |

Rule classes deliberately managed outside the base config: type-aware rules (types config), counted escape hatches (ratchet config, §8), test-file rules (a test config consumed by the test-quality gate runner, following the evidence shape `scripts/test-quality/lint-tests*.oxlintrc.json`).

Anti-patterns: enabling a whole preset category with no per-rule row; copying the evidence override list wholesale; a threshold number in prose (§8); running two resolved-graph tools (dependency-cruiser plus a second architecture checker) against the same tree; swapping the default toolchain to Biome or ESLint wholesale instead of adopting either for a recorded local gap (for example reaction-compiler rules oxlint has not ported, run as an extra `check-full` stage); mutation testing (Stryker) as a default gate instead of a nightly opt-in.

## 5. Custom rule mechanism

Custom AST rules are rung 3 (last resort) in the §4 ladder. Evidence shape: `product/.oxlintrc.json` carries boundary restrictions in config while `product/scripts/oxlint-plugin/` carries shape rules.

Middle rung before rung 3: a shallow pattern rule needing no type information may be written as an ast-grep (`sg`) YAML rule with `sg test` fixtures (§4 rung 2.5), which is also the only declarative option for non-TypeScript files in a multi-language target. For TypeScript shapes needing types (the evidence secret-equality shape included), `jsPlugins` stays the mechanism because ast-grep matches concrete syntax without types, scope, or control flow; the three-line justification records the ast-grep attempt as part of the rung-2 result.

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
| Resolved import graph (alias-resolved edges, re-export chains, circular dependencies) | dependency-cruiser in `check-full`: config generated from the `guard-data.json` `layers` table (`templates/.dependency-cruiser.cjs.tmpl`), one downward-only rule per layer plus a `no-circular` rule; this is the compensating layer for the §14 alias/re-export partials. One resolved-graph tool per target — no second architecture checker beside it |
| Whole-repo reachability (transitive edges, cycle classes) | Consistency audit script in `check-full` (§7) for registry pattern rules; dependency-cruiser for the resolved graph |

Violation message format: linter message names the rule id and the fix (import through the public surface, depend downward only). Custom boundary rules take their hint from the hints module (§5).

Allowed/forbidden pair discipline: §12 seeds carry one forbidden deep-relative import and one forbidden cross-layer import; §12 probes carry one allowed downward import through the public surface.

Domain note: realm/audience layer names are §13 slots. The mechanism ships; the layer names come from the target owner.

## 7. Whole-repo mechanisms

| Mechanism | Tool shape | Command (target entrypoint) | Data key |
| --- | --- | --- | --- |
| Consistency audit (registry rules over all package targets) | Template runner `templates/scripts/consistency/check-consistency.mjs.tmpl`: reads the `consistency.rules` registry from guard-data, walks each target root, extracts import edges by regex scan (documented approximation in the template header for registry pattern rules; resolved-alias graph rules run through dependency-cruiser in §6). Finding format `path:line: consistency/<id>: wrong: fix`. Staged-path mode runs through lint-staged in `check-fast` | `node scripts/consistency/check-consistency.mjs --all` inside `check-full` | `guard-data.json` keys `consistency.rules`, `consistency.targets` |
| Backend structure audit | Template runner `templates/scripts/structure/check-backend-structure.mjs.tmpl`: required dirs/files, directory fan-out cap, forbidden exports per layer glob, relative-import cycle detection; shrink-only baseline with `--strict` posture | `node scripts/structure/check-backend-structure.mjs --strict` inside `check-full` | `guard-data.json` key `structure.backend` |
| Frontend structure audit | Template runner `templates/scripts/structure/check-frontend-structure.mjs.tmpl`: generic data-driven engine (feature shape, ui-closed catalog consumers, stylesheet token ledger, story-per-component presence). Rule ids live in guard-data as SLOT examples, not copied from any evidence repo catalogue | `node scripts/structure/check-frontend-structure.mjs --strict` inside `check-full` | `guard-data.json` keys `structure.frontend`, `frontend` |
| Schema/naming vocabulary | Template runner `templates/scripts/structure/check-schema-naming.mjs.tmpl`: vocabulary-file-driven checks (map-name derivation, reserved words, vocabulary membership, data patterns) over a light schema block parser; missing vocabulary file fails closed | `node scripts/structure/check-schema-naming.mjs` inside `check-full` | `guard-data.json` keys `schemaNaming.vocabulary`, `schemaNaming.schemaPath`, `schemaNaming.rules` |
| Generated drift | Regenerate into a temp tree, diff against the committed tree, fail on difference or untracked generated files. Wired in `check-full` as the labelled SLOT command stage (`SLOT_GENERATED_DRIFT_COMMAND` from `generated.regenerateCommand` data); the target provides the command per generator | SLOT stage inside `check-full` | `guard-data.json` keys `generated.dirs`, `generated.regenerateCommand` |
| Dead code (residue) | Template runner `templates/scripts/residue/check-residue.mjs.tmpl` plus `knip.json.tmpl` config: spawns the configured knip command, filters findings through the reasoned allowlist template (`residue-allowlist.json.tmpl`), fails stale allowlist entries, ratchets counted noise classes against a shrink-only baseline. Missing tool or unparseable output prints NOT CHECKED and exits nonzero | `node scripts/residue/check-residue.mjs --check-baseline --strict` inside `check-full` | `guard-data.json` keys `residue.knipCommand`, `residue.knipConfig`, `residue.allowlist`, `residue.baseline` |
| Duplication | jscpd over production sources via the ratchet template `--duplication` stage and the `.jscpd.json.tmpl` config (the evidence repo passes min-lines/min-tokens as CLI flags instead of a config file; the template carries the same knobs as config). Clone counts ratcheted per file | `node scripts/ratchet/check-ratchets.mjs --duplication` inside `check-full` | `guard-data.json` keys `duplication.minLines`, `duplication.minTokens`, `duplication.command`, `duplication.baseline` |
| Security advisories | Template runner `templates/scripts/security/check-lockfile-advisories.mjs.tmpl`: parses the lockfile packages section, queries the configured advisory endpoint in batches, fails at or above the data severity threshold, honours ignore entries with reason/expiry (expired entries fail). Deliberate difference from the evidence repo: offline or endpoint failure prints `ADVISORY NOT CHECKED` and exits nonzero here; the evidence runner warns and passes offline, and this profile forbids that posture | `node scripts/security/check-lockfile-advisories.mjs` inside `check-full` | `guard-data.json` keys `advisories.lockfile`, `advisories.endpoint`, `advisories.threshold`, `advisories.ignoreFile` |
| Secret scanning | gitleaks over staged content at commit scope and over the committed tree at full scope; allowlist paths require §9 registry entries | `gitleaks protect --staged` stage in `check-fast`; `gitleaks detect` stage in `check-full` | `.gitleaks.toml`; `guard-data.json` key `secrets.allowlistPaths`; `exemptions.json` (§9) |
| Publishing correctness (flag-gated) | `SLOT_PUBLISHING_COMMAND` from guard-data runs publint plus arethetypeswrong over the packed tarball (exports/types resolution across module modes); internal `tsc` cannot see tarball-level mistakes, which is why this stage exists | Flag stage in `check-full`, only when `publishing.enabled` is true; disabled prints `SKIP publishing (disabled in guard-data)` | `guard-data.json` keys `publishing.enabled`, `publishing.command` |
| Monorepo version consistency (flag-gated) | `SLOT_MONOREPO_COMMAND` from guard-data runs sherif by default (zero-config multiple-version and root-convention checks) or syncpack when per-package version exceptions are intentional | Flag stage in `check-full`, only when `monorepo.enabled` is true | `guard-data.json` keys `monorepo.enabled`, `monorepo.tool`, `monorepo.command` |
| Type coverage ratchet (flag-gated) | `SLOT_TYPE_COVERAGE_COMMAND` measures implicit-`any` share that `no-explicit-any` and the escape-hatch ratchet only partially see; the measured value becomes `typeCoverage.atLeast` and may only rise | Flag stage in `check-full`, only when `typeCoverage.enabled` is true; never a 100% mandate | `guard-data.json` keys `typeCoverage.enabled`, `typeCoverage.command`, `typeCoverage.atLeast` |
| Docs lint (flag-gated) | `SLOT_DOCS_LINT_COMMAND` from guard-data runs typos (template `.typos.toml.tmpl`, report fixtures through the §9 registry) and markdownlint over docs trees when the target carries docs | Flag stage in `check-full`, only when `docsLint.enabled` is true | `guard-data.json` keys `docsLint.enabled`, `docsLint.command`; `typos.toml` |
| Test-cost audit | Template runner `templates/scripts/test-quality/check-test-cost.mjs.tmpl`: flags DOM-environment declarations on files that never touch a DOM API (node-environment promotion), fake-timer use in shared-environment DOM files (isolation promotion), tautological expects, and Playwright `waitForTimeout` sleeps. Filename-suffix environment routing (node/dom/isolated suffixes in guard-data `testCost`) is the preferred declaration shape; docblock pragmas are audited the same way | `node scripts/test-quality/check-test-cost.mjs` inside `check-full` | `guard-data.json` keys `testCost.roots`, `testCost.domSuffixes`, `testCost.isolatedSuffix`, `testCost.domAllowlist` |
| Query-pattern audit | Template runner `templates/scripts/performance/check-query-patterns.mjs.tmpl`: data-access calls (names from guard-data `performance.queryCallNames`) inside loop/callback blocks — the N+1 shape. Tripwire only; the scaling query-count tests of §11 are the compensating layer for helper-hidden queries | `node scripts/performance/check-query-patterns.mjs` inside `check-full` | `guard-data.json` keys `performance.queryCallNames`, `performance.queryBudgets` |
| Bundle budget (flag-gated, frontend) | `SLOT_BUNDLE_COMMAND` from guard-data runs the target's byte-budget tool (size-limit class) over the built frontend bundle; thresholds start at the measured size plus headroom and only shrink | Flag stage in `check-full` (frontend surface), only when `bundle.enabled` is true | `guard-data.json` keys `bundle.enabled`, `bundle.command` |
| Query fingerprint scan | `attachPrismaCapture` in `templates/scripts/test-quality/query-fingerprint.mjs.tmpl` records (sql, caller) from the Prisma query event during integration tests; the module CLI groups by (caller, normalised SQL) and compares counts to the shrink-only baseline (§11) | CLI over the records file the test wiring emits, inside the `tests` stage flow of `check-full` | `guard-data.json` keys `performance.queryFingerprints.*`; baseline file under `scripts/baselines/performance/` |

Evidence: `product/scripts/README.md` (read 2026-12-30) maps each mechanism to its directory and command: `consistency/`, `structure/`, `residue/` with `knip.json` configs, baseline and allowlist files under `scripts/baselines/`.

Staged versus whole-tree discipline: `check-fast` runs per-file mechanisms on staged paths and whole-repo mechanisms only where the mechanism is cheap and deterministic on staged scope. `check-full` runs every mechanism whole-tree. The staged/whole-tree line is recorded per mechanism in the inventory (§15).

## 8. Size/coverage ratchets

Single-source thresholds: `scripts/guard-data.json` in the target (template `guard-data.json.tmpl`). Evidence shape: `product/scripts/shared/size/size-thresholds.json` (read 2026-12-30) holds per-target `complexity`, `maxParams`, `maxDepth`, `maxImports`, `fileLinesHard` keys.

Example starting points seen in evidence repos — project decides. These numbers are observations from `product/scripts/shared/size/size-thresholds.json`, not mandates: complexity 15, maxParams 6, maxDepth 4, maxImports 25, file lines hard cap 500. A target records its own chosen numbers in `guard-data.json` and cites keys, never digits, in prose.

Mechanisms:

- Metrics gate on staged files (`templates/scripts/size/lint-metrics.mjs.tmpl`): the runner lists staged sources via `git diff --cached`, measures each file, and fails only when a metric exceeds its guard-data threshold **and** exceeds the same metric at HEAD for that path — new or grown violations block the commit, pre-existing over-threshold debt stays owned by the baselines below. A file absent at HEAD compares against empty metrics, so a new over-threshold file blocks. Evidence shape: `product/scripts/size/lint-metrics.mjs --staged`, run first in the evidence pre-commit chain.
- Baseline ratchets: per-target, per-metric baseline JSON under `scripts/baselines/size/`; counts may only shrink. Update command rewrites a baseline only downward and refuses growth (evidence: `check-size-baselines.mjs --update-baseline` contract in `product/scripts/baselines/README.md`).
- Escape-hatch ratchet: a warn config (`.oxlintrc.ratchet.json`) measures counted escape hatches per file (double assertion, non-null assertion class rules); a ratchet runner compares counts to `scripts/baselines/ratchet/` baselines and fails on growth in either direction until the shrink update runs. Evidence: `product/scripts/ratchet/check-ratchets.mjs` (read 2026-12-30).
- Duplication ratchet: jscpd clone counts per file against a baseline; update lowers only. Evidence: `check-ratchets.mjs --duplication`. The exact jscpd major version is pinned in `devDependencies`; a major bump re-measures the baseline before adoption, never silently.
- Type-coverage ratchet (flag-gated, §7): `typeCoverage.atLeast` in guard-data starts at the first measured value and only rises through the same update discipline; the stage never enters `check-fast`.
- Query budgets: `performance.queryBudgets` in guard-data holds one `maxStatements` ceiling per hot route/service id, asserted by the §11 scaling tests. A budget increase is a data-file edit recorded in the inventory with a reason; decreases need no ceremony. Budgets are ceilings that catch growth, while the scaling equality assertion is what actually proves the absence of per-row queries (§11).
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
- Gitleaks allowlist paths (§7) require a matching registry entry (`rule` = `secrets/gitleaks`) and are recorded with it in the inventory (§15).

## 10. Enforcement wiring

Entrypoints (target names fixed by contract) and evidence mapping:

| Contract entrypoint | Target implementation | Evidence-repo equivalent |
| --- | --- | --- |
| `lint-edited-file` | `node scripts/tools/lint-edited-file.mjs` — reads hook JSON on stdin, lints the one edited file (base config, plus type-aware config for source files), exit 2 on findings, output capped at a `guard-data.json` line key | `product/scripts/tools/lint-edited-file.mjs`, wired in `product/.claude/settings.json` PostToolUse on `Edit|Write|MultiEdit` |
| `check-fast` | `node scripts/tools/check-fast.mjs` — formatter check, base lint, metrics on staged scope, lint-staged (consistency on staged paths, per-project `tsc` for touched packages), gitleaks staged scan | Husky pre-commit chain in `product/.husky/pre-commit`: metrics → `pnpm format` → `pnpm lint` → `pnpm exec lint-staged`, with `.lintstagedrc.js` project mapping |
| `check-full` | `node scripts/tools/check-full.mjs` — fail-fast stages in template order: formatter check, base lint, type-aware lint, lint-tests gate, secret scan, consistency audit, dependency-cruiser resolved-graph audit, test-cost audit, query-pattern audit, backend + frontend structure audits, schema-naming, size baselines, escape-hatch ratchet, duplication ratchet, residue, advisories, coverage floors, generated drift (SLOT command), schema/OpenAPI gate (SLOT command), tests (`SLOT_TEST_COMMAND`, the target runner stage), guard tests (`node --test` over the guard-test glob), contract tests, per-project typecheck, then the flag-gated stages (publishing correctness, monorepo consistency, type-coverage ratchet, docs lint, bundle budget), each printing its SKIP line when its guard-data flag is disabled. Every `scripts/...` path in the template ships as a template under `templates/scripts/` (typecheck maps from `templates/typecheck.mjs.tmpl`) | `pnpm lint` plus `pnpm lint:residue` plus `pnpm lint:advisories` in `product/package.json`, run whole-tree at pre-push |

Wiring rules:

- Git hooks call entrypoints by name. Pre-commit calls `check-fast`. Pre-push calls `check-full`. Husky or native hooks both satisfy the wiring; the hook file content is the entrypoint call plus `set -e` discipline. Husky remains the default for a TypeScript-pure target; lefthook replaces husky+lint-staged only when discover selects one multi-language runner for a monorepo, with the entrypoints unchanged. When the target selects Conventional Commits, the optional commit-msg hook (`templates/hooks/commit-msg.tmpl`) runs commitlint against the convention recorded in guard-data `commitConvention`; release automation (semantic-release, release-please) stays outside this profile — the skill discovers the commit convention, it does not operate releases.
- Agent post-edit hook: harness PostToolUse-style hook receives stdin JSON with the edited file path under a tool-input key (evidence shape: `tool_input.file_path` in `product/scripts/tools/lint-edited-file.mjs`). On findings: stderr text, exit 2, lines capped (evidence cap constant 30 in the evidence script; target stores its cap in `guard-data.json`). On a non-linted path: exit 0.
- AI workflow instructions: the managed block from `templates/ai/AGENTS.md.tmpl` syncs into the canonical `AGENTS.md` (per-harness adapters and merge rules per [ai-workflow.md](../../references/ai-workflow.md)) at generate time and on every guard change. Regeneration is idempotent and preserves content outside the markers; the verify phase re-runs the sync and expects zero diff.
- Typecheck staging discipline: lint-staged maps a touched package directory to its named `tsc` projects so a contracts-only change typechecks every consumer project. Evidence: `TYPECHECK_PROJECTS` table in `product/.lintstagedrc.js` and the bounded-concurrency runner `product/scripts/tools/typecheck.mjs`.
- CI: ask the provider at discover time. Default none installs no CI file and leaves pre-push as the top gate. A selected provider installs the matching optional template; the check job runs `check-full` and nothing else. When the selected provider is GitHub, the installed workflow also carries a separate workflow-guard job (actionlint + zizmor) over `.github/workflows`, and every action reference in the installed workflow files is pinned by full commit SHA, kept current by a Dependabot `github-actions` configuration with a cooldown. When CI is selected, reviewdog may present `check-full` findings as PR annotations in `added` filter mode; it changes presentation only, never the verdict, and a target adopting it records the choice in the inventory. Evidence repos carry no CI config in tree (checked 2026-12-30: no `.github/`, no `.gitlab-ci.yml` under `product/`); hook-only enforcement without CI is a named §14 limit, not a silent pass.
- Speed budgets and hook placement: guard-data `speedBudgets` slots (`editLoopMs`, `commitMs`, `pushMs`, optional `perStageMs`) are project-decided starting points. `check-fast` (commit path) runs only staged-scope stages by default — `lint-metrics --staged` plus lint-staged (format/lint/typecheck on staged files) — prints per-stage durations, and fails when a stage or the total exceeds its commit budget. `check-full` (push path) prints durations and warns over the push budget. Whole-repo stages (consistency, dependency-cruiser resolved graph, secret history scan, structure, residue, advisories, coverage) stay push-side unless the target measures one inside the commit budget and records it in the §10 stage table (stage | scope | placement | budget | measured). A slow commit hook is a halt condition: narrow scope or move placement in the same build.
- No silent skip: a missing node/toolchain binary, an offline advisory source, or a missing sibling package fails the running gate with a named cause. Advisory posture example: the evidence runner warns and passes offline; this profile forbids that posture for the target — offline advisory failure is a blocked result recorded in the inventory until the owner selects a mirror or an explicit accepted-risk entry in §9.

## 11. Self-tests of guards

- Location rule: test beside rule (`<rule>.test.mjs` next to `<rule>.mjs`), following the evidence layout in `product/scripts/oxlint-plugin/`.
- Runner: `node --test "scripts/**/*.test.mjs"` (evidence script name `test:scripts` in `product/package.json`).
- Coverage per mechanism: custom rule tests (§5), hints completeness test (every reported structural id has a hint), boundary checker cases, baseline shrink-only refusal, registry loader failures (unknown key, stale entry, expired entry), coverage floor checker below-floor and expired-exception cases, lint-edited-file stdin parsing and cap behaviour, dependency-cruiser config generation from guard-data (a layer removed from guard-data disappears from the generated rules), and flag-stage SKIP behaviour in `check-full` (disabled flag skips with its line; enabled flag with a missing tool fails).
- Guard tests run inside `check-full`. A mechanism with no test and no seed does not ship.
- Test-smell gate: the lint-tests config (`templates/lint-tests-gate.oxlintrc.json.tmpl`) runs at `error` for assertion-less tests (`expect-expect` over the configured assert-function names), duplicate titles, focused tests, and excessive nesting (`max-nested-describe` at the guard-data-style slot value); disabled tests stay `warn` as visible skip debt that may only shrink against the inventory count. The jest plugin family is blind to `node:test` and Playwright files (asserted in the evidence repo), so a target using those runners authors the §5 plugin shapes (`test-no-assertion`, `no-focus-skip` class rules) for those trees and records them `partial` until seeded (§14).
- DOM-environment necessity (test cost): the suite default environment is `node`. DOM is declared per file (docblock pragma) or per runner project by filename suffix (`testCost.domSuffixes`, with an isolated suffix for files that mutate shared worker state through fake timers). `check-test-cost.mjs` (§7) fails a DOM-declaring file that never touches a DOM API and a shared-environment file that uses fake timers; `testCost.domAllowlist` covers files whose subject renders DOM indirectly, each glob recorded in the inventory (§14 partial).
- Vacuous-test shapes caught by the same script: tautological expects (`expect(x).toBe(x)`, literal self-equality) and fixed sleeps (`waitForTimeout`) fail `check-full`; polling assertions (`expect.poll`, auto-retrying locators) are the recorded fix shapes.
- Query-performance tests: for each hot route/service path, a scaling test runs the operation at two input sizes (for example 1 and 50 ids) through a counting fake delegate or the ORM query-event hook and asserts the query count is equal, plus the §8 `performance.queryBudgets` ceiling. A result-only test passes under N+1; the count assertion is the guard. Eager/lazy choices surface here: a lazy relation touched per row inflates the large-fixture count and fails the equality assertion.
- Query fingerprint sweep: the scaling tests guard nominated hot paths; the sweep guards everything else the integration suite touches. Test setup attaches `attachPrismaCapture` (query-fingerprint.mjs) to the client, persists records at teardown, and the CLI compares (caller, fingerprint) group counts against `scripts/baselines/performance/query-fingerprints.json`: a new fingerprint or a grown count fails, `--update-baseline` only shrinks and refuses new keys. Known fingerprints are adopted gradually through §9 entries (`rule` = `perf/query-fingerprint`, caller glob as `path`, expiry mandatory) mirrored into guard-data `performance.queryFingerprints.allowlist` — never a bare config ignore. This is the runtime pattern the Ruby Prosopite gem uses (SQL fingerprint plus call-stack grouping); the static query-pattern audit above remains the tripwire, the sweep is the net.
- Slow-test budgets: runner slow-test reporting (Vitest `slowTestThreshold` class) is report-only in this profile; a per-file duration gate against a shrink-only baseline is a §15 deferred slot with a measured-baseline trigger, because durations are machine-relative.
- Behavior/contract-test gate: `templates/contract-tests/route-guard.test.mjs.tmpl` runs inside `check-full` after the guard tests. It loads the declared route inventory (`route-inventory.json.tmpl`: method, path, expected guards, expectation rows) and the registered routes through a target-provided lister module (`SLOT_LISTER_MODULE`), then asserts inventory equality, per-route guard declaration, and expectation completeness. Domain-invariant expectations (audit recording, masking, approval/financial-lock style behaviours per route) stay as SLOT data rows in the inventory (`expectations: [{kind, detail}]`); the skeleton asserts their presence and shape, while each target wires its own invariant checks behind its lister. A route in code but absent from the inventory, or in the inventory but unregistered, fails the gate.

## 12. Seed verification recipe

Table lives in `seeds/README.md` in this profile. Recipe:

1. Clean-tree pass: run `check-fast` and `check-full` on the target tree with seeds absent. Both exit 0 (registered exemptions report by rule and path).
2. Per-seed fail: copy one seed into the matching source path class, run the seed command from the seeds table, confirm non-zero exit or the expected finding signature, revert the copy. Seed removal is part of this step: the copy leaves the tree and no seed stays in application scope.
3. False-positive probes: add each probe file, run its entrypoint, confirm exit 0.
4. Post-edit hook test: run `lint-edited-file` with a sample stdin JSON record naming a violating file; confirm exit 2 and capped output. Repeat on the clean probe; confirm exit 0.
5. Entrypoint dry run: invoke all three entrypoints by name on the clean tree.
6. Timing row: time the commit path (`check-fast`) and push path (`check-full`) on the clean tree (cold run; stage-internal timers print per-stage ms, or `/usr/bin/time -p` around the entrypoint). Record durations next to the `speedBudgets` values in the §10 stage table. Commit path over budget halts until placement or scope changes and the timing passes.

Seed classes shipped in `seeds/`: stock lint, type-aware gate, custom rule, boundary, size, suppression, test-quality, test-cost DOM (`test-cost-dom.seed.ts`), tautology (`tautology.seed.ts`), query-loop (`query-loop.seed.ts`), query fingerprint records (`query-fingerprint.seed.json`). The §7 secret scan is seeded by a target-planted dummy credential written into the temp copy at §12 time (no credential-shaped fixture ships in this repo). The §6 resolved-graph audit is seeded by the boundary seed copied under its layer path and run through the dependency-cruiser stage in addition to its per-file rule. Probe classes: clean allowed import, clean test with assertion, clean secret-safe comparison.

## 13. Domain slots

| Slot | Value type | Owner in target | Consuming mechanism |
| --- | --- | --- | --- |
| `SLOT_PLUGIN_NAME` | Plugin namespace string | Target tech lead | §5 registration, base config `jsPlugins` |
| `SLOT_AI_DATA_FILE` / `SLOT_AI_INVENTORY_PATH` / `SLOT_AI_LAYER_SUMMARY` / `SLOT_AI_FORBIDDEN_SUMMARY` / `SLOT_AI_TEST_COMMAND` | Data-file and inventory paths, generated layer and forbidden-shape summaries from guard-data, test command | Target tech lead | §10 AI-workflow sync (`templates/ai/AGENTS.md.tmpl`) |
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
| `SLOT_GITLEAKS_ALLOWLIST_PATH` | Path glob allowlisted in `.gitleaks.toml` | Target tech lead with §9 entry | §7 secret stage (`secrets` data) |
| `SLOT_PUBLISHING_ENABLED` / `SLOT_PUBLISHING_COMMAND` | Flag and packed-tarball publint+arethetypeswrong command | Target tech lead | §7 publishing stage (`publishing` data) |
| `SLOT_MONOREPO_ENABLED` / `SLOT_MONOREPO_TOOL` / `SLOT_MONOREPO_COMMAND` | Flag, selected tool (`sherif` default, `syncpack` for exceptions), and its command | Target tech lead | §7 monorepo stage (`monorepo` data) |
| `SLOT_TYPE_COVERAGE_ENABLED` / `SLOT_TYPE_COVERAGE_COMMAND` / `SLOT_TYPE_COVERAGE_AT_LEAST` | Flag, measurement command, measured ratchet floor | Target tech lead | §7/§8 type-coverage stage (`typeCoverage` data) |
| `SLOT_DOCS_LINT_ENABLED` / `SLOT_DOCS_LINT_COMMAND` / `SLOT_TYPOS_EXCLUDE_GLOB` / `SLOT_TYPO_WORD` / `SLOT_CORRECT_WORD` | Flag, docs-lint command (typos/markdownlint), typos exclude glob and dictionary example words | Target tech lead | §7 docs stage (`docsLint` data, `typos.toml`) |
| `SLOT_COMMIT_CONVENTION` | Commit convention string; `conventional` enables the commit-msg hook | Target tech lead | §10 commit-msg hook (`commitConvention` data) |
| `SLOT_TEST_ROOT` / `SLOT_TEST_FILE_PATTERN` / `SLOT_DOM_SUFFIX` / `SLOT_ISOLATED_SUFFIX` / `SLOT_DOM_ALLOWLIST_GLOB` | Test-cost audit roots, test-file pattern, DOM and isolated filename suffixes, indirect-DOM allowlist globs | Target tech lead | §7 test-cost audit (`testCost` data) |
| `SLOT_QUERY_CALL_NAME` / `SLOT_QUERY_BUDGET_ID` / `SLOT_QUERY_BUDGET_ROUTE` / `SLOT_QUERY_BUDGET_MAX` | Data-access call names for the loop audit; query-budget ids, routes, ceilings | Target architect / tech lead | §7 query-pattern audit, §8 budgets, §11 scaling tests (`performance` data) |
| `SLOT_FINGERPRINT_ENABLED` / `SLOT_FINGERPRINT_MIN_N` / `SLOT_QUERY_FINGERPRINT_BASELINE` / `SLOT_FINGERPRINT_ALLOWLIST_GLOB` / `SLOT_FINGERPRINT_CALLER` / `SLOT_FINGERPRINT_SQL` / `SLOT_FINGERPRINT_MAX` | Fingerprint scan enable flag, group minimum, baseline path, caller allowlist globs; baseline entry key parts and ceiling | Target tech lead | `performance.queryFingerprints` data, §7/§11 scan, baseline template |
| `SLOT_BUNDLE_ENABLED` / `SLOT_BUNDLE_COMMAND` | Flag and byte-budget command for the built frontend bundle | Target tech lead | §7 bundle stage (`bundle` data) |
| `SLOT_TEST_COMMAND` / `SLOT_TEST_MAX_NESTED` | Target test-runner command for the `tests` stage; max describe nesting in the lint-tests gate | Target tech lead | §10 `tests` stage, lint-tests gate config |

Template-local placeholders (bound at install time by the target tech lead): threshold keys `SLOT_COMPLEXITY_MAX`, `SLOT_PARAMS_MAX`, `SLOT_DEPTH_MAX`, `SLOT_IMPORTS_MAX`, `SLOT_FILE_LINES_MAX`, `SLOT_MIN_LINES`, `SLOT_MIN_TOKENS`, `SLOT_DEFAULT_FLOOR`, `SLOT_MODULE_FLOOR`; data keys `SLOT_CONSISTENCY_RULE_ID`, `SLOT_AREA_NAME`, `SLOT_VOCABULARY_PATH`, `SLOT_REGENERATE_COMMAND`, `SLOT_KNIP_CONFIG`, `SLOT_GENERATED_DIR`, `SLOT_LAYER_ID`, `SLOT_ALLOWED_LAYER_ID`, `SLOT_SRC_ROOT`, `SLOT_TARGET_NAME`, `SLOT_NODE_VERSION`; registry fields `SLOT_EXEMPT_PATH`, `SLOT_REASON_ONE_SENTENCE`, `SLOT_OWNER`, `SLOT_REVIEW_DATE`; plugin example values `SLOT_SECRET_NAME_PATTERN`, `SLOT_FIX_HINT_TEXT`, `SLOT_CONSTANT_TIME_COMPARE_CALL`. Seed fixture identifiers (`SLOT_SEED_SUITE`, `SLOT_SEED_CASE_WITHOUT_ASSERTION`, `SLOT_PROBE_SUITE`, `SLOT_PROBE_CASE_WITH_ASSERTION`, `SLOT_FORBIDDEN_HELPER`, `SLOT_FORBIDDEN_LAYER`, `SLOT_ALLOWED_HELPER`, `SLOT_ALLOWED_SIBLING`, `SLOT_UI_PRIMITIVE`, `SLOT_UI_CATALOG_PATH`, `SLOT_SEED_WRONG_MAP_NAME`, `SLOT_STALE_RULE_ID`, `SLOT_PATH_THAT_DOES_NOT_EXIST`) are inert example labels inside fixtures; they carry no domain value and may stay literal in the copied seed. Script-stage placeholders (templates/scripts/, contract-tests/, lint-tests gate): consistency `SLOT_TARGET_ID`, `SLOT_TARGET_ROOT`, `SLOT_SPECIFIER_PATTERN`, `SLOT_DEEP_RELATIVE_RULE_ID`, `SLOT_MAX_UP`, `SLOT_FIX_TEXT`, `SLOT_EXCLUDE_GLOB`; backend structure `SLOT_BACKEND_ROOT`, `SLOT_REQUIRED_DIR`, `SLOT_REQUIRED_FILE`, `SLOT_DIR_FANOUT_MAX`, `SLOT_FORBIDDEN_EXPORT_RULE_ID`, `SLOT_EXPORT_PATTERN`, `SLOT_CYCLE_CHECK`, `SLOT_BACKEND_STRUCTURE_BASELINE`; frontend structure `SLOT_FRONTEND_ROOT`, `SLOT_FEATURE_ROOT`, `SLOT_REQUIRED_FEATURE_FILE`, `SLOT_ALLOWED_CONSUMER_GLOB`, `SLOT_FORBIDDEN_TOKEN_PATTERN`, `SLOT_STYLESHEET_GLOB`, `SLOT_STORY_GLOB`, `SLOT_COMPONENT_GLOB`, `SLOT_REQUIRE_STORY`, `SLOT_FRONTEND_STRUCTURE_BASELINE`; schema naming `SLOT_SCHEMA_RULE_ID`, `SLOT_SCHEMA_VOCAB_RULE_ID`, `SLOT_RESERVED_WORD`, `SLOT_GLOSSARY_WORD`, `SLOT_SCHEMA_NAMING_BASELINE`; size `SLOT_SIZE_BASELINES_DIR`, `SLOT_STAGED_SOURCE_PATTERN`; ratchet `SLOT_RATCHET_PATTERN_ID`, `SLOT_RATCHET_REGEX`, `SLOT_RATCHET_BASELINE`, `SLOT_DUPLICATION_BASELINE`; residue `SLOT_KNIP_COMMAND`, `SLOT_JSCPD_COMMAND`, `SLOT_JSCPD_CONFIG`, `SLOT_RESIDUE_ALLOWLIST`, `SLOT_RESIDUE_BASELINE`, `SLOT_UNKNOWN_FILE`; advisories `SLOT_ADVISORY_IGNORE_FILE`; coverage `SLOT_COVERAGE_GROUP_DEPTH`; gates `SLOT_SCHEMA_GATE_COMMAND`, `SLOT_GUARD_TEST_GLOB`; contract tests `SLOT_EXPECTATION_KIND`, `SLOT_EXPECTATION_DETAIL`; speed budgets `SLOT_SPEED_EDIT_LOOP_MS`, `SLOT_SPEED_COMMIT_MS`, `SLOT_SPEED_PUSH_MS`, `SLOT_STAGE_NAME`, `SLOT_STAGE_BUDGET_MS` (project-measured numbers, §10); CI pins `SLOT_CHECKOUT_SHA`, `SLOT_PNPM_SETUP_SHA`, `SLOT_SETUP_NODE_SHA`, `SLOT_SETUP_PYTHON_SHA`, `SLOT_PYTHON_VERSION`, `SLOT_ZIZMOR_VERSION`, `SLOT_ACTIONLINT_VERSION`.

Excluded example values — never copied as defaults: evidence-repo layer and realm names, evidence module names in coverage floors, evidence error-type names in the types config, evidence baseline counts, evidence advisory-ignore ids. Mechanism shapes only.

## 14. Known limits

| Limit | Affected mechanism | Behaviour |
| --- | --- | --- |
| Indirection bypass: a forbidden call reached through a wrapper, re-export, or dynamic import evades pattern-based boundary and custom rules that match direct syntax | §6 boundaries, §5 custom rules | Label `partial` in the inventory for the affected rule; whole-repo consistency audit (§7) is the compensating layer, labelled partial for the same reason |
| Alias and re-export chains hide the originating package from per-file import rules | §6 | `partial` for per-file rules; the §6 dependency-cruiser stage resolves alias/re-export edges in `check-full`, so the fast gate stays pattern-only while the full gate decides merges |
| Secret scanning depends on gitleaks rulesets matching the target credential shapes; a shape outside the default rules plus the target allowlist escapes detection | §7 secret stage | `partial` for the affected shape |
| Type-aware rule coverage differs between the `tsgolint` and successor backends; a rule present in one backend may be absent in the pinned one | §2 type-aware lint, §4 types config | `partial` until the adopted rule list is re-checked against the installed backend (§4 item 5) |
| DOM-necessity audit is lexical: a test whose subject touches the DOM through helpers or imported components shows no DOM token in the test file | §7 test-cost audit, §11 | `partial`; `testCost.domAllowlist` records the known indirect cases file by file, and a false promotion fails the test run itself at the `tests` stage |
| Query-pattern audit tracks loop blocks lexically; a query hidden in a helper invoked from the loop, or a lazy relation access with no call syntax, is invisible to it | §7 query-pattern audit | `partial`; §11 scaling query-count tests are the compensating layer for hot paths |
| Fingerprint normalisation is regex-based, not a SQL parse: escaped quotes, mixed literal/parameter IN lists, and dialect quoting can split one shape into two fingerprints; caller selection from async stacks can pick a framework frame | §11 fingerprint sweep | `partial`; a split shape surfaces as a new-baseline-key finding to adjudicate, and caller patterns are target-tuned slots |
| The jest-plugin lint-tests gate does not analyse `node:test` or Playwright test files | §11 test-smell gate | `partial` for those trees until §5 plugin shapes cover them and are seeded |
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
| Deep SAST beyond pattern rules (Semgrep/CodeQL slot) | `deferred` | The owner supplies a Semgrep ruleset or the target adopts GitHub code scanning; neither is a default gate (§4 anti-patterns) |
| License/SBOM gate over published packages | `deferred` | The owner publishes an SPDX allow/deny policy; the gate then runs `npm sbom` output through a policy script in `check-full` (trigger data: the policy list as guard-data) |
| Mutation testing (Stryker-class) | `deferred` | A core module is nominated and a first mutation score is measured; the score then ratchets nightly (incremental/changed-files mode may enter PRs), never as a default commit-path gate |
| Per-file test-duration budget | `deferred` | Runner JSON duration output is parsed by a target stage and a shrink-only per-file baseline is measured on the target machine class (§11 slow-test note) |

Generation method: hand-written table maintained with each rule change, plus a drift check in `check-full` when a generator exists. A script rule graduates to a linter rule only when the linter rule reports every finding the script reported (evidence rule in `product/scripts/README.md`); the inventory row records the graduation with both tool names.
