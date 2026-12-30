# Python Profile

Executable guidance for a Python guard-lint system built on stock tooling first, custom AST checks last.
No Python guard system exists in the evidence workspace (`product/`, `product-backend/` are TypeScript and Go). Every mechanism in this profile derives by analogy from the TypeScript and Go profiles, with toolchain facts verified against current documentation in §2 (Context7, 2026-12-30). The 0.3.0 batch additionally verified the formatter `--check` spelling (official docs plus a local `ruff` 0.17.7 run), selected Bandit as the stock SAST tool, and selected jscpd as the stock duplication tool (§2); those rows cite web documentation lookup, not Context7.
Target-side entrypoint names are fixed by contract: `lint-edited-file`, `check-fast`, `check-full`. §10 maps each name to its Python implementation.

Convention chosen for this profile: entrypoints are Python scripts under `scripts/` (`scripts/lint-edited-file.py`, `scripts/check-fast.py`, `scripts/check-full.py`), invoked as `python3 scripts/<name>.py`. No Makefile layer. Git hooks and CI call the same three script paths.

## 1. Detection

Signals, checked in the target tree root:

| Signal | Witness |
| --- | --- |
| `pyproject.toml` exists | A project file with a `[project]` table or tool tables in §3 |
| `setup.cfg` or `setup.py` exists (secondary) | Legacy project metadata; the target migrates guard config into `pyproject.toml` (§3) |

### Scope: backend-only

This profile is backend-only by scope. Python targets serve the backend surface; the shared/backend/frontend surface grid lives in the TypeScript profile. A frontend need in a Python project routes to the TypeScript profile frontend surface (or a future frontend profile), never to invented frontend rules in this profile. Every template, rule, and seed in this profile carries surface `backend` (§3, §12).

Rules:

- `pyproject.toml` selects this profile. The `[tool.ruff]`, `[tool.mypy]`, `[tool.importlinter]`, `[tool.vulture]`, `[tool.bandit]`, and `[tool.coverage]` tables in §3 are the guard-relevant subset.
- A monorepo selects this profile once per Python package. Each package carries its own `pyproject.toml` guard tables or one shared root file named in the inventory (§15).
- Priority: a tree matching this profile and another language profile is a multi-language target. One profile per language package.

## 2. Canonical toolchain

Research method: Context7 documentation lookup per role on 2026-12-30 (library resolution, then documentation queries). No tool was installed for this batch. Per-role outcomes:

| Role | Chosen | Context7 library id | Doc facts relied on |
| --- | --- | --- | --- |
| Formatter + linter | Ruff | `/astral-sh/ruff` | One tool provides lint rules and formatting (`ruff check`, `ruff format`). Rule selection is explicit: `[tool.ruff.lint] select` / `ignore` / `extend-select`, with CLI precedence over file config. Default rule set covers the `F`, `E`, `B`, `UP`, `RUF` categories among others. Per-file scoping exists as `lint.per-file-ignores` (pattern-to-rule-code mapping, negation supported). Complexity is stock: McCabe `C901` with `[tool.ruff.mccabe] max-complexity`, and Pylint-derived `PLR0912` (max-branches) / `PLR0915` (max-statements) with `[tool.ruff.lint.pylint]` settings. Import sorting is a stock rule family (isort-derived `I`). Inline suppression exists as `# noqa: CODE` comments, and unused suppressions raise `RUF100`. |
| Custom-rule host | None in Ruff — stdlib `ast` checker (§5) | `/astral-sh/ruff` FAQ | Ruff documentation states Ruff does not support custom lint rules; popular Flake8 plugins are re-implemented natively in Ruff. Custom gaps therefore use a separate `ast`-based checker owned by the target (§5), not a Ruff plugin. |
| Type checker | mypy | `/python/mypy` | `strict` mode exists as a single flag and as a documented config-file equivalent list. Per-module overrides exist in `pyproject.toml` as `[[tool.mypy.overrides]]` with a `module` key plus per-module options (documented examples: `disallow_untyped_defs`, `warn_return_any`, `ignore_missing_imports`). Per-module error-code enable/disable also exists (`enable_error_code` / `disable_error_code`), and `warn_unused_ignores` is part of the documented strict-equivalent set. |
| Import boundaries | import-linter | `/import-linter/import-linter` | Declarative contracts in `pyproject.toml` as `[[tool.importlinter.contracts]]` with `name` and `type`. The `layers` contract takes an ordered `layers` list from higher to lower level, supports `containers` (relative layer names under parent modules) and `root_packages` for multi-package trees. The tool description names `independence` and `forbidden` contract types alongside `layers`. |
| Dead code | Vulture | `/jendrikseipp/vulture` | CLI scan over files/directories; `--min-confidence` gates reporting (100 reports only certain dead code); whitelist files join the scan as extra paths; configuration in `pyproject.toml` under `[tool.vulture]` (`min_confidence`, `exclude`, `ignore_decorators`, `ignore_names`, `paths`). |
| Security advisories | pip-audit | `/pypa/pip-audit` | Audits a requirements file, a local project path, `--locked` lockfiles, or the active environment against a vulnerability service (`osv`, `pypi`, `esms`). `--strict` fails the audit when any dependency is skipped. Exit 1 when known vulnerabilities remain. `--ignore-vuln` suppresses by vulnerability id (aliases supported). |
| Coverage | coverage.py | `/coveragepy/coveragepy` | Configuration in `pyproject.toml` under `[tool.coverage.run]` (`omit` patterns verified) and report options; `coverage report --fail-under=MIN` exits 2 below the floor. Branch coverage mode exists (`--branch`). |
| Test runner + test smells | pytest, Ruff `PT` family, `guardcheck` test rules (§5, §11) | Ruff `/astral-sh/ruff`; pytest-tidy (web lookup, 0.3.0 batch next round) | Ruff `PT` covers pytest style/shape (fixtures, parametrize, raises breadth). It does not detect assertion-less or tautological tests; those two shapes ship as `guardcheck` rung-3 rules (§5) instead of adopting the beta-stage pytest-tidy plugin by default (§15 deferred row). |

| SAST (per-code security) | Bandit, plus the Ruff `S` family as the fast subset | Bandit docs (web lookup, 0.3.0 batch) | Per-code security checks are organised in plugin families (the `B101`–`B506` range in the Bandit documentation). The Ruff `S` family covers a subset (for example swallowed-exception and assertion-style rules) inside the existing Ruff stage at `check-fast` scope; it does not replace Bandit. Bandit is the stock SAST stage in `check-full` (§7, §10). Semgrep and CodeQL remain adoption slots for framework rulesets or dataflow depth, never defaults (§7, §14, §15). |
| Duplication | jscpd | jscpd docs (web lookup, 0.3.0 batch) | Token-based clone detection over whole trees: exact (Type-1) matching by default, with identifier/literal-insensitive and similarity modes. Ruff carries no duplicate-code rule (verified by a local `ruff rule all` listing in the 0.3.0 batch). jscpd is the stock duplication tool when the target toolchain can run Node; pylint `R0801` duplicate-code is the zero-new-runtime alternative; the rung-2 token-hashing script remains the fallback when neither is adoptable (§7, §14). |

Rejected candidates, with the docs-grounded reason per candidate:

| Candidate | Role | Outcome | Reason |
| --- | --- | --- | --- |
| Pyright (`/microsoft/pyright`) | Type checker | Rejected for this profile | Verified capable: `typeCheckingMode` levels (`off`, `basic`, `standard`, `strict`) and per-tree `executionEnvironments` overrides in `[tool.pyright]` both exist in the returned docs. Rejected on singularity only: one type checker per project keeps one error vocabulary and one override mechanism. mypy per-module overrides carry the brownfield ratchet in §4 with the same mechanism class. A project standardized on Pyright swaps the §2 row and the `[tool.mypy]` table for `[tool.pyright]`; every other section stands. |
| Flake8 plus plugins (route via Ruff FAQ) | Formatter + linter | Rejected | Ruff re-implements the popular Flake8 plugins natively and the FAQ positions custom rules as unsupported by design. A second linter stack would duplicate rule selection for no verified gain. Flake8-style custom plugin rules are replaced by the §5 checker. |
| Custom AST boundary checker as primary boundary mechanism | Import boundaries | Rejected as primary; retained as rung 3 in §5–§6 | import-linter `layers` contracts are declarative in `pyproject.toml` with ordered layers and containers, which covers the layer model cleanly at rung 1. A hand-written checker becomes the source of truth only for shapes contracts cannot state (test-only imports, forbidden calls). |
| Pylint `R0801` duplicate-code as the sole duplication tool | Duplication | Alternative, not primary | Verified in the 0.3.0 batch to exist with no new runtime, but its whole-module clone reporting is noisy on multi-line calls (upstream issue open at verification time) and it pulls a second linter stack into dev dependencies. jscpd (§2 chosen row) is primary when Node is available in the target toolchain; `R0801` is the recorded alternative when it is not. The §7 rung-2 script stays as fallback, labelled `partial` in §14 only while it is the mechanism in use. |
| Semgrep or CodeQL as the default SAST tool | Security | Slot, not default | Both were considered in the 0.3.0 batch. Semgrep needs no build and carries framework rulesets, but adopting it by default imports a ruleset-ownership decision the target has not made; CodeQL is deeper but assumes a GitHub build environment. Bandit (§2 chosen row) is the zero-extra-service stock tool. A target records a Semgrep or CodeQL slot in the inventory (§15) only when the owner supplies the ruleset or the platform. |
| pytest-tidy as the default test-smell tool | Test-script guards | Flag-gated slot (§15) | Its rule catalog (test-without-assertion, `assert True`, self-compare, sleep/network smells) overlaps the shipped `guardcheck` test rules (§5). The plugin was beta-stage at verification, so the profile ships the two core shapes itself and records pytest-tidy as an adoption slot with a trigger, per the stock-first ladder: a verified stock tool replaces the rung-3 rule only when it reports every finding the rule reports (§15 graduation rule). |
| Ruff formatter `--check` flag spelling | Formatter gate | Verified (0.3.0 batch) | The official formatter documentation defines `ruff format --check` as the no-write gate: exit 0 when every file is formatted, exit 1 listing files that would be reformatted, exit 2 on an abnormal stop. A local `ruff` 0.17.7 run in the 0.3.0 batch confirmed both exits (unformatted file → 1, formatted file → 0). §10 keeps `ruff format --check` as the gate command with no adoption-time re-verification duty beyond pinning the Ruff version in dev dependencies. |

Brownfield rule (binding for §4): a partially typed project starts type checking scoped to new or changed code. Concretely: mypy runs whole-tree in `check-full` with `[[tool.mypy.overrides]]` entries per legacy module glob carrying relaxed settings (`disallow_untyped_defs = false`, selected error codes disabled), each override justified by an exemptions-registry entry (§9) with reason, owner, and expiry. Strictness ratchets up per module as annotations land: an override tightens by registry expiry or by a recorded module milestone. A permanent weak global config and a big-bang strict run are both forbidden outcomes.

## 3. Config templates

Install rule for every row: copy the template into the target project, strip the `.tmpl` suffix, replace every `SLOT_` value. A template with a live config name never sits inside this skill repo.

| Template file | Target path | Slot values |
| --- | --- | --- |
| `templates/pyproject.toml.tmpl` | `pyproject.toml` (guard tables merged into the project file) | `SLOT_PROJECT_NAME`, `SLOT_PYTHON_VERSION`, `SLOT_LINE_LENGTH`, `SLOT_RULE_CATEGORY`, `SLOT_IGNORED_RULE`, `SLOT_TEST_GLOB`, `SLOT_MAX_COMPLEXITY`, `SLOT_MAX_BRANCHES`, `SLOT_MAX_STATEMENTS`, `SLOT_SRC_ROOT`, `SLOT_LEGACY_MODULE_GLOB`, `SLOT_HIGH_LAYER`, `SLOT_MID_LAYER`, `SLOT_LOW_LAYER`, `SLOT_ROOT_PACKAGE`, `SLOT_COVERAGE_FAIL_UNDER`, `SLOT_BANDIT_SKIP`, `SLOT_TEST_ROOT`, `SLOT_TEST_TIER_MARKER` |
| `templates/boundaries.json.tmpl` | `scripts/guard-data/boundaries.json` | `SLOT_SERVICE_GLOB`, `SLOT_SECRET_NAME_PATTERN`, `SLOT_SUPPRESSION_ALLOWED_PATH`, `SLOT_MONEY_MODULE_GLOB`, `SLOT_TEST_ONLY_MODULE`, `SLOT_ASSERT_CALL_PREFIX`, `SLOT_QUERY_CALL_NAME`, `SLOT_QUERY_BUDGET_ID`, `SLOT_QUERY_BUDGET_MAX` |
| `templates/.jscpd.json.tmpl` | `.jscpd.json` | `SLOT_JSCPD_MIN_LINES`, `SLOT_JSCPD_MIN_TOKENS`, `SLOT_JSCPD_THRESHOLD`, `SLOT_JSCPD_IGNORE_GLOB` |
| `templates/.gitleaks.toml.tmpl` | `.gitleaks.toml` | `SLOT_GITLEAKS_ALLOWLIST_PATH` |
| `templates/scripts/test-quality/query_fingerprint.py.tmpl` | `scripts/test-quality/query_fingerprint.py` | Runtime fingerprint scan (§11): SQLAlchemy/Django capture helpers, normalize/group/baseline logic, CLI with shrink-only `--update-baseline` |
| `templates/scripts/test-quality/test_query_fingerprint.py.tmpl` | `scripts/test-quality/test_query_fingerprint.py` | Beside-rule `unittest` cases for the fingerprint module (§11) |
| `templates/scripts/guard-data/query-fingerprints.json.tmpl` | `scripts/guard-data/query-fingerprints.json` (path slot in boundaries) | `SLOT_FINGERPRINT_CALLER`, `SLOT_FINGERPRINT_SQL`, `SLOT_FINGERPRINT_MAX` |
| `templates/coverage-floors.json.tmpl` | `scripts/guard-data/coverage-floors.json` | `SLOT_PACKAGE_PATH`, `SLOT_PACKAGE_FLOOR`, `SLOT_DEFAULT_FLOOR` |
| `templates/exemptions.json.tmpl` | `scripts/guard-data/exemptions.json` | `SLOT_RULE_ID`, `SLOT_PATH`, `SLOT_REASON_ONE_SENTENCE`, `SLOT_OWNER`, `SLOT_REVIEW_DATE` |
| `templates/guardcheck/__init__.py.tmpl` | `scripts/guardcheck/__init__.py` | Package marker |
| `templates/guardcheck/main.py.tmpl` | `scripts/guardcheck/main.py` | Registry entry point (rung 3, last resort) |
| `templates/guardcheck/rules.py.tmpl` | `scripts/guardcheck/rules.py` | Finder/rule split; five example rules (rung 3) |
| `templates/guardcheck/test_guardcheck.py.tmpl` | `scripts/guardcheck/test_guardcheck.py` | `unittest` cases beside the rules (rung 3) |
| `templates/lint-edited-file.py.tmpl` | `scripts/lint-edited-file.py` | `SLOT_SRC_GLOB`, `SLOT_MAX_OUTPUT_LINES` |
| `templates/check-fast.py.tmpl` | `scripts/check-fast.py` | `SLOT_SRC_ROOT`, `SLOT_CHANGED_ONLY_TOOL` |
| `templates/check-full.py.tmpl` | `scripts/check-full.py` | `SLOT_SRC_ROOT`, `SLOT_BOUNDARIES_PATH`, `SLOT_REQUIREMENTS_FILE` |
| `templates/hooks/pre-commit.tmpl` | `.githooks/pre-commit` | Calls `check-fast` |
| `templates/hooks/pre-push.tmpl` | `.githooks/pre-push` | Calls `check-full` |
| `templates/.pre-commit-config.yaml.tmpl` | OPTIONAL `.pre-commit-config.yaml` | Local-hook form of the same entrypoints; installs only when the project uses the pre-commit framework |
| `templates/hooks/claude-post-edit-hook.json.tmpl` | Hook registration snippet (merge into the harness settings) | `SLOT_HARNESS_SCRIPT_PATH` |
| `templates/ai/AGENTS.md.tmpl` | `AGENTS.md` (managed block; canonical home per [ai-workflow.md](../../references/ai-workflow.md)) | `SLOT_AI_DATA_FILE`, `SLOT_AI_INVENTORY_PATH`, `SLOT_AI_LAYER_SUMMARY`, `SLOT_AI_FORBIDDEN_SUMMARY`, `SLOT_AI_TEST_COMMAND` |
| `templates/ci/github-check.yml.tmpl` | OPTIONAL `.github/workflows/check.yml` | Calls `check-full`; installs only when the owner selects GitHub. Slots: `SLOT_CHECKOUT_SHA`, `SLOT_SETUP_PYTHON_SHA`, `SLOT_ZIZMOR_VERSION`, `SLOT_ACTIONLINT_VERSION` (workflow-guard job, §10) |
| `templates/ci/gitlab-check.yml.tmpl` | OPTIONAL `.gitlab-ci.yml` | Calls `check-full`; installs only when the owner selects GitLab |
| `templates/docs/lint-inventory.md.tmpl` | `docs/lint-inventory.md` | Inventory skeleton (§15) |

Placeholder rule: every `SLOT_` string in a template binds to a §13 slot or a §3 value source. Threshold numbers never appear as literals in templates. Template order follows the §4 ladder: `pyproject.toml` stock tables first, `boundaries.json` rung-2/3 data next, `guardcheck/` skeleton last with a LAST RESORT header.

## 4. Stock rule selection

Decision ladder (stock-first) — build on stock tooling first. A rule enters at the lowest rung that can express it. Move up a rung only when the rung below demonstrably cannot express the rule; the profile author records the failed rung test per rule in the inventory (§15).

| Rung | Mechanism | Use when |
| --- | --- | --- |
| 1. Stock + declarative config | Ruff rules via `[tool.ruff.lint] select` (including the `S` SAST subset), formatter config, mypy modes/overrides, import-linter contracts, Vulture config, Bandit `[tool.bandit]` config, jscpd config, gitleaks config, pip-audit flags, coverage config | The check is per-file or per-package and a verified stock tool states it |
| 2. Whole-repo/consistency script | A checker script reading `boundaries.json` and the single-source guard data | The check is impossible per-file: generated drift, whole-tree duplication counts, exemption-registry staleness, coverage-floor comparison per package |
| 2.5 Declarative pattern rules | ast-grep (`sg`) YAML rules over the tree-sitter concrete syntax tree, with `sg test` fixtures beside each rule | The rule is a shallow source pattern (call/assignment/import shapes) that config cannot state, but no name resolution, types, scope, or control flow is needed. Anything needing those stays at rung 3 |
| 3. Custom AST rule (last resort) | Stdlib `ast` checker (§5) | A named gap remains after rungs 1–2: typed AST shape (call arguments, compare operands, exception-handler bodies, test-body assertions) that config and scripts cannot decide soundly. Ruff explicitly supports no custom rules, so rung 3 is a separate checker by necessity, not preference |

Rung test per rule: state the rule in one sentence, attempt rung 1 expression, record the exact missing capability when rung 1 fails, attempt rung 2, record the exact missing capability when rung 2 fails. Only then open rung 3.

Selection method:

1. Ruff selection is explicit-on: `[tool.ruff.lint] select` lists rule families by decision; `ignore` removes named rules with reasons recorded in the inventory. The default set is a starting point to audit, never an adopted wholesale preset. Verified selection mechanics (§2): `select` sets the base set, `extend-select` adds families, `ignore` subtracts named rules, CLI selection overrides file selection.
2. Adopt complexity/size stock settings by key: `[tool.ruff.mccabe] max-complexity` for `C901`, `[tool.ruff.lint.pylint]` branch/statement limits for the `PLR` family. Example starting points — project decides: max-complexity 10 (the value in the returned Ruff docs example), branch and statement limits chosen per codebase and recorded as config values, never as prose digits.
3. Per-file scoping uses `lint.per-file-ignores` for test trees and generated code. A per-file ignore is a scoped, visible decision in config; broad patterns require an exemptions-registry entry (§9).
4. Type checking selection follows the §2 brownfield rule: global settings strict-leaning, per-module `[[tool.mypy.overrides]]` relaxations time-boxed through §9. `warn_unused_ignores` joins the strict set so stale `# type: ignore` comments fail instead of accumulating.
5. SAST and duplication selection: the Ruff `S` family joins the explicit `select` list (§2), and Bandit runs as the whole-tree SAST stage in `check-full` with `[tool.bandit]` skips recorded in the inventory; a broad skip (a whole plugin family) requires a §9 registry entry. Duplication selects exactly one mechanism per target, recorded as `duplication.tool` in `boundaries.json`: `jscpd` when the toolchain runs Node, `pylint` (`R0801`) when it must not gain a Node runtime, or `script` for the §7 rung-2 fallback. Running two duplication tools against the same tree is an anti-pattern.
6. Test-script selection: the Ruff `PT` family joins the explicit `select` list for pytest idiom/shape rules; assertion-less and tautological tests are covered by the §5 `guardcheck` test rules, not by a second plugin stack. Test files keep the stock per-file ignores of §4 item 3, narrowed to named PT codes with inventory reasons.

Anti-patterns: `select = ["ALL"]` with no per-family row; a second linter adopted to cover one rule family Ruff lacks (rung 3 checker instead); a permanent weak mypy config with no override expiry; a Semgrep or CodeQL default with no owner-supplied ruleset; two duplication tools on one tree; a Bandit plugin-family skip with no §9 entry.

## 5. Custom rule mechanism

Custom AST rules are rung 3 (last resort) in the §4 ladder. Necessity is structural: Ruff docs state custom lint rules are not supported, so every rung-3 gap lands in a separate checker owned by the target.

Per custom rule, the author records in the inventory (§15) a three-line justification stating why rungs 1–2 were insufficient:

1. Rung 1 result: the stock rule or config pattern attempted, and the exact capability it lacks.
2. Rung 2 result: the whole-repo script shape attempted, and the exact capability it lacks (for example: the decision needs call arguments inside one function, which a path/count script cannot see soundly).
3. Rung 3 acceptance: the named AST gap the custom rule closes.

Mechanism:

- Host: stdlib `ast` plus `tokenize`/`io` for comment shapes. No third-party analyzer framework. The checker is a small package (`scripts/guardcheck/` in the target): `main.py` is the registry and CLI, `rules.py` holds finder functions returning findings.
- Registration: one `RULES` list in `main.py`. A rule absent from the list does not run. The registry loads `boundaries.json` once and passes the data to every finder.
- Fix hint mandatory: every finding prints `path:line: rule: what is wrong: what to do`; the fix text is part of the rule definition.
- Test beside rule: `test_guardcheck.py` sits beside `rules.py`, feeding AST snippet strings to each finder (valid and invalid cases). §11 fixes the runner choice.
- Output contract: rule id under the `guard/` namespace, file and line from the AST node, message naming the fix. Exit 1 on any finding in gate mode.

Middle rung before rung 3: a shallow pattern rule that needs no name resolution may be written as an ast-grep (`sg`) YAML rule with `sg test` fixtures instead of a `guardcheck` finder (§4 rung 2.5). The boundary is capability, recorded in the inventory per rule: ast-grep matches concrete-syntax shapes only, so a rule that must resolve what a name refers to, what type it has, or how control reaches it (for example the operand-name logic in `guard/no-secret-equality`) stays in this §5 checker. Rung 3 remains last resort below ast-grep, and the three-line justification (§5 steps 1–3) records the ast-grep attempt as part of the rung-2 result.

Example rules in the skeleton (`rules.py.tmpl`), each with its rung-1 failure reason:

| Rule | Rung 1 attempt and missing capability |
| --- | --- |
| `guard/no-print-in-service` | Stock linter print rules are global per file class at best; the service-layer-only scope plus the logging-API destination in the message needs path data from `boundaries.json` and call-shape inspection together |
| `guard/no-secret-equality` | No verified stock rule compares operand names against a secret vocabulary with a constant-time fix message |
| `guard/no-swallowed-except` | Blanket exception rules flag handler types, not the handler-body shape (pass-only body) combined with the log-or-raise fix contract |
| `guard/no-suppression-comment` | Ruff `RUF100` flags unused `noqa` directives only; a used `noqa` or `# type: ignore` passes stock. The ban needs a token-level scan against the §9 registry |
| `guard/no-float-for-money` | Money-module scoping plus the `float()` call shape is target-domain data; no verified stock rule binds the two |
| `guard/test-no-assertion` | Ruff `PT` covers pytest shape, not assertions (§2); a test body without an `assert` or an assert-prefixed call is invisible to stock rules. Helper-hidden assertions are the named `partial` limit (§14) |
| `guard/test-tautology` | No stock rule in the verified set flags `assert True` or `x == x` as a test smell; the compared-shape decision is one AST pattern |
| `guard/no-query-in-loop` | Stock linters see calls, not loop nesting joined with data-access call names from `boundaries.json`; the N+1 shape needs loop context plus target-owned call vocabulary (§11 scaling tests are the compensating layer) |

## 6. Import/module boundaries

Decision: stock boundary tool first. import-linter `layers` contracts in `pyproject.toml` (§2 verified) carry the layer model at rung 1: one contract per layer stack, `layers` ordered higher to lower, `containers` when layers sit under module containers, `root_packages` for multi-package trees. An `independence` contract (tool-named type, §2) covers sibling packages that must not import each other. The alternative — deciding every boundary in a hand-written checker over a boundaries data file — is rejected as the primary mechanism because the verified contract config states the same model declaratively with a stock CLI verdict.

Layer model data home: the `[[tool.importlinter.contracts]]` tables in `pyproject.toml` are the single source for layer order. `boundaries.json` carries only what contracts cannot state: test-only module prefixes, service path globs for rung-3 rules, forbidden-call slots, money-module globs, suppression-allowed paths. `boundaries.json` never restates layer order.

Enforcement split:

| Edge kind | Mechanism | Rung |
| --- | --- | --- |
| Layer direction (higher may import lower, never the reverse) | import-linter `layers` contract | 1 |
| Sibling independence | import-linter `independence` contract | 1 |
| Forbidden module anywhere | import-linter `forbidden` contract type, or a Ruff banned-api style pattern where the target configures one; contract form preferred for one verdict surface | 1 |
| Test-only module imported from production code; service-layer call shapes | `guardcheck` rules reading `boundaries.json` | 3, with recorded justification |

Violation message format: import-linter reports the broken contract by name with the offending import chain; `guardcheck` findings print `path:line: rule: wrong: fix` (§5). Both surfaces enter `check-full` (§10); the layers contract also enters `check-fast` because it is fast and per-package decidable.

Seed pair discipline: §12 carries one boundary violation (lower-layer import reversed) and one clean downward import probe.

## 7. Whole-repo mechanisms

| Mechanism | Shape | Command (target wiring) | Data key |
| --- | --- | --- | --- |
| Generated drift | Regenerate into a temp tree, diff against the committed tree, fail on difference or untracked files in generated dirs | `python3 scripts/check-generated.py` stage inside `check-full` (target writes this runner per generator; skeleton pattern in §10) | `boundaries.json` key `generated.dirs`, `generated.regenerateCommand` |
| Dead code | Vulture over source roots with a whitelist file for framework entry points | `python3 scripts/check-full.py` stage: `vulture <src> <whitelist>` | `[tool.vulture]` in `pyproject.toml` |
| SAST (per-code security) | Bandit whole-tree over source roots; the Ruff `S` subset already runs per-file inside the lint stage (§4 item 5) | `python3 scripts/check-full.py` stage: `bandit -r <src>` | `[tool.bandit]` in `pyproject.toml` |
| Secret scanning | gitleaks over staged content at commit scope and over the committed tree at full scope; findings route through the §9 registry and the `.gitleaks.toml` allowlist | `gitleaks protect --staged` stage in `check-fast`; `gitleaks detect` stage in `check-full` | `.gitleaks.toml`; `exemptions.json` (§9) |
| Duplication | Stock jscpd over source roots with the `.jscpd.json` threshold gate (primary, §2/§4 item 5); pylint `R0801` when no Node runtime is adoptable; rung-2 token-hashing script with per-file clone ratchet (§8) only as fallback | Duplication stage inside `check-full`, selecting the tool by `boundaries.json` `duplication.tool` | `.jscpd.json`; `boundaries.json` keys `duplication.tool`, `duplication.minTokens`, `duplication.maxClones` |
| Structure/naming facts | Rung-2 script over the tree (file-name schemes, package layout) reading `boundaries.json` | Structure stage inside `check-full` | `boundaries.json` key `structure` |
| Exemption staleness | Registry checker (§9) | Registry stage inside `check-full` | `exemptions.json` |
| Coverage floors | coverage.py report plus a per-package floor comparison script (§8) | Coverage stage inside `check-full` | `coverage-floors.json` |
| Test-script smells | Ruff `PT` family in the lint stage plus `guard/test-no-assertion` and `guard/test-tautology` (§5) | Lint and `guardcheck` stages | `[tool.ruff.lint] PT`; `boundaries.json` key `assert_call_prefixes` |
| Query-in-loop audit | `guard/no-query-in-loop` (§5): data-access call names from guard data inside a loop body | `guardcheck` stages | `boundaries.json` keys `query_call_names`, `performance.queryBudgets` |
| Scaling query-count tests | Target tests assert statement count stays flat as input grows (§11 pattern); budgets by route id in guard data | Tests stage inside `check-full` (the assertion lives in the target's own tests) | `boundaries.json` key `performance.queryBudgets` |
| Query fingerprint scan | Capture helpers in `templates/scripts/test-quality/query_fingerprint.py.tmpl` record (sql, caller) during integration tests; groups by (caller, normalised SQL) and compares counts to the shrink-only fingerprint baseline (§11) | CLI stage over the records file inside `check-full` test wiring (target emits records from its test session) | `boundaries.json` keys `performance.fingerprintMinN`, `performance.fingerprintBaseline`, `performance.fingerprintAllowlist`; baseline file `query-fingerprints.json` |

Staged versus whole-tree discipline: `check-fast` runs Ruff (including the `S` subset) and the boundary contracts on changed scope, the §5 checker on changed files, and the gitleaks staged scan. Whole-repo mechanisms run in `check-full`, including Bandit, the duplication stage, and the gitleaks committed-tree scan; none of those three enters the commit path. The line per mechanism is recorded in the inventory (§15).

Environment rule: a whole-repo step that needs a lockfile, a network advisory source, or a sibling tree names the missing input and fails. pip-audit runs with `--strict` (§2) so a skipped dependency is a failure, never a pass.

## 8. Size/coverage ratchets

Single-source thresholds: Ruff/mypy config keys for per-function limits, `boundaries.json` keys for script-stage limits, `coverage-floors.json` for coverage. No threshold digit appears in prose; profiles and docs cite keys.

Mechanisms:

- Function size/complexity: Ruff `C901` via `[tool.ruff.mccabe] max-complexity`, `PLR0912`/`PLR0915` via `[tool.ruff.lint.pylint]` branch/statement limits (§4). Example starting point seen in verified docs — project decides: max-complexity 10.
- File/module size: rung-2 script stage over `boundaries.json` keys (lines per file, statements per module), shrink-only baselines in the stage output file owned by the script.
- Duplication: the stock jscpd gate is the `threshold` value in `.jscpd.json` (a percentage the owner sets from the first measured run, then only lowers); the §7 fallback script keeps its per-file clone-count ratchet through the baseline discipline below. Either way the starting number comes from measurement in the target, never from this profile.
- Coverage floors: `[tool.coverage.run]` omit/source patterns plus `coverage-floors.json` per-package floors with a `defaultFloor` key. The floor checker compares `coverage report` output per package, fails below-floor packages, and refuses floor decreases in its update mode. A package without an entry inherits `defaultFloor` and fails closed until the owner sets a module value. Example starting point — project decides: default floor chosen by the target and recorded in `coverage-floors.json` only.
- Baseline discipline: baseline update commands rewrite counts only downward and refuse growth or new entry kinds beyond policy keys in `boundaries.json`. Hand edits that grow a baseline fail checker recomputation in `check-full`.

## 9. Exemptions

Suppression decision (docs-grounded, §2): Ruff honours `# noqa: CODE` comments, and `RUF100` flags unused `noqa` directives. Stock coverage of the suppression ban is therefore partial by construction: a used suppression passes Ruff. This profile completes the ban at rung 3 with `guard/no-suppression-comment` (§5), a token-level scan that fails on every `# noqa`, `# type: ignore`, and Bandit `# nosec` directive outside a registry entry. mypy `warn_unused_ignores` (§4) is the type-checker backstop for stale ignores. Gitleaks allowlist entries (§7) require a matching registry entry and are recorded together with it in the inventory (§15). Target code carries no suppression comment without a registry entry.

Registry (sole escape path): `scripts/guard-data/exemptions.json` (template `exemptions.json.tmpl`). Entry fields:

| Field | Requirement |
| --- | --- |
| `rule` | Exact rule id (stock code or `guard/` id) |
| `path` | Exact file or narrow glob |
| `reason` | One sentence naming the constraint |
| `owner` | Person or team |
| `expiry` | Review date; an expired entry fails the checker |

Commands and failures:

- List: `python3 scripts/list-exemptions.py` (target writes this thin registry printer, or runs the checker with `--list-exemptions`) prints every entry sorted by rule and path.
- Expired entry: `check-full` fails.
- Stale entry (no matching finding and no matching directive): `check-full` fails.
- Ruff `per-file-ignores` patterns broader than one directory class require a registry entry (§4).

## 10. Enforcement wiring

Entrypoints (target names fixed by contract, scripts convention per §1 header):

| Contract entrypoint | Target implementation | Stages |
| --- | --- | --- |
| `lint-edited-file` | `python3 scripts/lint-edited-file.py` — reads hook JSON on stdin (`tool_input.file_path`), formats and lints the one edited file (Ruff format write on that file, Ruff check, `guardcheck` on that file), exit 2 on findings, output capped at a `boundaries.json` line key | Edit loop |
| `check-fast` | `python3 scripts/check-fast.py` — Ruff format check, Ruff check (including the `S` subset), mypy on changed/new-module scope per the §2 brownfield rule, import-linter contracts, `guardcheck` on changed files, gitleaks staged scan. Scope: staged-files / changed-packages only | Pre-commit (commit path) |
| `check-full` | `python3 scripts/check-full.py` — format check, full Ruff check, full mypy, import-linter, `guardcheck` whole-tree, Vulture, Bandit SAST, duplication stage (stock tool per §7), gitleaks detect, generated drift, pip-audit `--strict`, tests, coverage floors, guard self-tests (§11) | Pre-push and CI |

Wiring rules:

- Git hooks (canonical form): `.githooks/pre-commit` calls `python3 scripts/check-fast.py`; `.githooks/pre-push` calls `python3 scripts/check-full.py`. Hook files carry `set -eu` discipline and `cd` to the repo top level.
- Pre-commit framework form (optional): `.pre-commit-config.yaml` with `repo: local` hooks invoking the same three script paths. A project installs one hook form, never both, and records the choice in the inventory. The framework form exists for projects standardized on it; the entrypoints do not change. For a new project adopting the framework form, `prek` is the recommended runner in the 0.3.0 batch: it consumes the same config shape, so the choice is runner-only and recorded in the inventory. The canonical `.githooks/` form remains the default when no framework is adopted.
- Agent post-edit hook: harness hook receives stdin JSON with the edited file path under `tool_input.file_path` (the same contract as the TypeScript and Go profiles). On findings: stderr text, exit 2, lines capped. On a non-Python or excluded path: exit 0. Registration snippet: `templates/hooks/claude-post-edit-hook.json.tmpl` (Claude-style settings shape). OpenCode, Codex, and Antigravity wiring invoke the same command through each harness hook mechanism of the installed version; the command line and stdin contract are identical, and the target re-verifies the registration shape at adoption time (discovery paths per harness: `references/harness-compatibility.md`).
- AI workflow instructions: the managed block from `templates/ai/AGENTS.md.tmpl` syncs into the canonical `AGENTS.md` (per-harness adapters and merge rules per [ai-workflow.md](../../references/ai-workflow.md)) at generate time and on every guard change. Regeneration is idempotent and preserves content outside the markers; the verify phase re-runs the sync and expects zero diff.
- CI: ask the provider at discover time. Default none installs no CI file and leaves pre-push as the top gate. A selected provider installs the matching optional template; the check job runs `python3 scripts/check-full.py` and nothing else. When the selected provider is GitHub, the installed workflow also carries a separate workflow-guard job (actionlint + zizmor) over `.github/workflows`, and every action reference in the installed workflow files is pinned by full commit SHA, kept current by a Dependabot `github-actions` configuration with a cooldown. When CI is selected, reviewdog may present `check-full` findings as PR annotations in `added` filter mode; it changes presentation only, never the verdict, and a target adopting it records the choice in the inventory.
- Speed budgets and hook placement: budgets are project slots in guard-data (`speedBudgets` in `boundaries.json` data or the project guard file; starting-point suggestions only, project measures its own repo). The commit path (`check-fast.py`) is staged-files / changed-packages scope only: Ruff and `guardcheck` over changed files, mypy over changed/new-module scope (§2 brownfield rule), import-linter contracts when measured cheap. Heavy stages are push/CI-only in `check-full.py`, never commit: whole-tree mypy, Vulture, Bandit, the duplication stage, the gitleaks committed-tree scan, generated drift, pip-audit `--strict` (network-dependent), tests, coverage floors, guard self-tests. The stage table (stage | scope | placement | budget | measured) is filled in the target project per the profile contract §10; a stage over the commit budget moves placement or narrows scope in the same build.
- No silent skip: pip-audit runs `--strict`; a missing lockfile, unavailable vulnerability service, absent sibling package, or missing tool binary fails the running stage with a named cause. A stage that cannot run is a blocked result in the report, never a pass.

## 11. Self-tests of guards

- Location rule: test beside rule. `scripts/guardcheck/test_guardcheck.py` sits beside `rules.py` and feeds AST/tokenizer snippet strings to each finder with valid and invalid cases.
- Runner choice rule: use the target project's own test runner when one exists (`pytest` in most teams). When no runner exists, the stdlib `unittest` form ships in the template and runs with one command: `python3 -m unittest scripts.guardcheck.test_guardcheck` from the repo root, or `python3 scripts/guardcheck/test_guardcheck.py` when the file carries a `unittest.main()` guard. The template test file carries the `unittest.main()` guard so both invocations work.
- Coverage per mechanism: every `guard/` rule has snippet cases, including the test rules (`guard/test-no-assertion` valid/invalid, `guard/test-tautology` constant/self-compare/real-compare, `guard/no-query-in-loop` in-loop/outside-loop); the registry loader failure path (missing `boundaries.json`) has a case; the suppression scan has used/unused directive cases; baseline shrink-only refusal and registry staleness have script-level cases in the target (rung-2 stages from §7–§9).
- Test-script guards (what a test must look like before it runs): Ruff `PT` (§4 item 6) for pytest shape — fixture scope, broad `raises`, duplicate parametrize ids — plus the two shipped `guardcheck` test rules for the shapes PT does not see: assertion-less tests and tautological assertions. A test that only calls helper functions which assert internally is the named FP limit of `test-no-assertion` (§14): the fix is an assert-prefixed helper name recorded in `assert_call_prefixes`, not a suppression comment.
- Redundant-test guards: the §7 duplication stage covers the test tree as well as sources (both roots enter the stage), so copied test bodies ratchet like copied production code. Skipped-test debt is counted, not banned outright: a `skip`/`xfail` marker without a registry-tracked reason in the test name or docstring is reported by the inventory review, and the count may only shrink when a baseline records it (§8 discipline).
- Missing-test linkage: coverage floors (§8) are the enforced mechanism. Patch (changed-lines-only) coverage is a §15 deferred slot with an owner-set threshold trigger; file-pairing (source changed, no test touched) stays advisory in the inventory because its false-positive rate on refactors is high.
- Query-performance tests (the compensating layer for §7's static audit): for each hot route or service path the target writes a scaling test — run the operation with a small fixture and a large fixture (for example 1 vs 50 ids) through a counting fake or an ORM statement counter, and assert the statement count is equal, plus a budget from `boundaries.json` `performance.queryBudgets` (`maxStatements` per budget id; raising a budget is a data-file edit recorded in the inventory, lowering needs none). Lazy loading surfaces here, not in static rules: enabling the ORM's raise-on-lazy mode inside the test session turns a lazy-load N+1 into a test failure at the exact access site.
- Query fingerprint scan (sweep form of the scaling pattern): integration tests record every statement with its first application caller (`attach_sqlalchemy_recorder` or `django_query_recorder` in `templates/scripts/test-quality/query_fingerprint.py.tmpl`); the CLI groups by (caller, normalised SQL fingerprint) and fails when a group at or over `performance.fingerprintMinN` has no baseline entry or exceeds its baseline count. Unlike a hand-written scaling test per route, the sweep covers every route the integration suite already exercises. Adoption is gradual through the §9 registry: an allowed fingerprint is an entry with `rule` = `perf/query-fingerprint` and the caller glob as `path`, expiring like any other entry; the baseline file itself only shrinks (`--update-baseline` refuses new keys and growth). The scan complements, never replaces, the scaling tests: a fingerprint at count 2 under the baseline can still be an N+1 on a hot route.
- Slow-test budget: `pytest --durations` reporting is available immediately; a per-test fail-slow gate is a §15 deferred slot (trigger: a fail-slow plugin adoption or a durations-baseline script the target measures in). Duration numbers never enter `check-fast`.
- Planted-fault minimum script: a seed script copies each §12 seed into a temp copy of a minimal sample tree, runs the matching stage command per seed, and prints a per-seed caught/missed line. Exit 0 when every seed is caught, 1 when a seed passes undetected, 2 when nothing was judged. The script, its sample tree, and its output are target artifacts created at adoption time following §12; this profile ships the seed fixtures and the recipe, not a runnable harness.
- Guard self-tests run inside `check-full`. A mechanism with no test and no seed does not ship.

## 12. Seed verification recipe

Table lives in `seeds/README.md` in this profile. Recipe:

1. Clean-tree pass: run `check-fast` and `check-full` on the target tree with seeds absent. Both exit 0 (registered exemptions report by rule and path).
2. Per-seed fail: copy one seed into the matching path class, run the seed command, confirm the expected exit or finding signature, revert the copy. Seed removal is part of this step: the copy leaves the tree and no seed stays in application scope.
3. False-positive probes: add each probe file, run its entrypoint, confirm exit 0.
4. Post-edit hook test: feed a sample stdin JSON record `{"tool_input":{"file_path":"<seed copy path>"}}` to `lint-edited-file.py`; confirm exit 2 and capped output. Repeat on a probe; confirm exit 0.
5. Entrypoint dry run: invoke all three entrypoints by name on the clean tree.

Seed classes shipped in `seeds/`: stock lint, format, type, boundary, custom rule (three shapes), size, suppression, test-quality, SAST (`sast.seed.py`), duplication (the `duplication-a`/`duplication-b` clone pair), test-tautology (`tautology.seed.py`), query-in-loop (`query-loop.seed.py`), query fingerprint records (`query-fingerprint.seed.json`). The secret-scanning seed is target-planted only: the §11 planted-fault script writes a dummy credential assignment into the temp copy, runs the gitleaks stage, and deletes it; no credential-shaped fixture ships in this repo. Probe classes: clean logging call, clean constant-time compare, clean test with assertion.

Outcome honesty: seed outcomes in `seeds/README.md` cite docs-verified rule codes where §2 verified them and `guard/` rule ids elsewhere. Every outcome must be re-confirmed in the target project during its own §12 verification, using the planted-seed script on a temp copy per §11, with the clean tree green. A seed expectation that fails re-confirmation is a profile defect to report, not a target defect to edit around.

## 13. Domain slots

| Slot | Value type | Owner in target | Consuming mechanism |
| --- | --- | --- | --- |
| `SLOT_PROJECT_NAME`, `SLOT_PYTHON_VERSION`, `SLOT_LINE_LENGTH` | Project metadata strings | Target tech lead | `pyproject.toml` templates |
| `SLOT_AI_DATA_FILE` / `SLOT_AI_INVENTORY_PATH` / `SLOT_AI_LAYER_SUMMARY` / `SLOT_AI_FORBIDDEN_SUMMARY` / `SLOT_AI_TEST_COMMAND` | Data-file and inventory paths, generated layer and forbidden-shape summaries from the data file, test command | Target tech lead | §10 AI-workflow sync (`templates/ai/AGENTS.md.tmpl`) |
| `SLOT_RULE_CATEGORY`, `SLOT_IGNORED_RULE` | Ruff rule family and rule codes | Target tech lead | `[tool.ruff.lint] select` / `ignore` |
| `SLOT_TEST_GLOB` | Path glob for test trees | Target tech lead | `per-file-ignores`, checker exclusions |
| `SLOT_MAX_COMPLEXITY`, `SLOT_MAX_BRANCHES`, `SLOT_MAX_STATEMENTS` | Threshold numbers, owner-chosen | Target tech lead | §8 Ruff settings |
| `SLOT_SRC_ROOT`, `SLOT_BOUNDARIES_PATH`, `SLOT_REQUIREMENTS_FILE` | Path strings | Target tech lead | §10 entrypoints |
| `SLOT_LEGACY_MODULE_GLOB` | Module glob for brownfield mypy overrides | Target tech lead with §9 registry entry | §2 brownfield rule, §4 overrides |
| `SLOT_HIGH_LAYER`, `SLOT_MID_LAYER`, `SLOT_LOW_LAYER`, `SLOT_ROOT_PACKAGE` | Import-linter layer module names | Target architect | §6 layers contract |
| `SLOT_SERVICE_GLOB` | Path glob for the service layer class | Target architect | `guard/no-print-in-service` |
| `SLOT_SECRET_NAME_PATTERN` | Regex over operand names | Target tech lead | `guard/no-secret-equality` |
| `SLOT_MONEY_MODULE_GLOB` | Path glob for money-handling modules | Target domain owner | `guard/no-float-for-money` |
| `SLOT_TEST_ONLY_MODULE` | Module prefix reserved for tests | Target architect | §6 rung-3 boundary data |
| `SLOT_SUPPRESSION_ALLOWED_PATH` | Narrow path glob per registry-backed exception | Target tech lead with §9 entry | `guard/no-suppression-comment` |
| `SLOT_DEFAULT_FLOOR`, `SLOT_PACKAGE_FLOOR`, `SLOT_COVERAGE_FAIL_UNDER`, `SLOT_PACKAGE_PATH` | Coverage numbers and package paths, owner-chosen | Target tech lead | §8 coverage stages |
| `SLOT_GENERATED_DIR`, `SLOT_GENERATE_COMMAND` | Path glob and regeneration command string | Target tech lead | `boundaries.json` `generated` keys, §7 drift stage |
| `SLOT_DUP_MIN_TOKENS`, `SLOT_DUP_MAX_CLONES` | Duplication script threshold numbers, owner-chosen | Target tech lead | `boundaries.json` `duplication` keys, §7 stage |
| `SLOT_DUP_TOOL` | One of `jscpd`, `pylint`, `script` (§4 item 5) | Target tech lead | `boundaries.json` `duplication.tool`, §7 stage selection |
| `SLOT_BANDIT_SKIP` | Bandit plugin id skipped in `[tool.bandit]` | Target tech lead with §9 entry for broad skips | `pyproject.toml` `[tool.bandit]` |
| `SLOT_JSCPD_MIN_LINES`, `SLOT_JSCPD_MIN_TOKENS`, `SLOT_JSCPD_THRESHOLD`, `SLOT_JSCPD_IGNORE_GLOB` | jscpd clone size, threshold, ignore glob, owner-measured | Target tech lead | `.jscpd.json`, §7 stage |
| `SLOT_CHECKOUT_SHA`, `SLOT_SETUP_PYTHON_SHA`, `SLOT_ZIZMOR_VERSION`, `SLOT_ACTIONLINT_VERSION` | Full commit SHAs pinning workflow actions and pinned versions of the workflow-guard tools | Target tech lead | CI template (§10) |
| `SLOT_GITLEAKS_ALLOWLIST_PATH` | Path glob allowlisted in `.gitleaks.toml` | Target tech lead with §9 entry | `.gitleaks.toml`, §7 secret stage |
| `SLOT_MAX_OUTPUT_LINES` | Hook output cap integer | Target tech lead | `lint-edited-file.py` |
| `SLOT_CHANGED_ONLY_TOOL` | Optional changed-scope tool name for the fast mypy stage | Target tech lead | `check-fast.py` |
| `SLOT_TEST_ROOT`, `SLOT_TEST_TIER_MARKER` | Test tree root and pytest tier marker entries | Target tech lead | `[tool.pytest.ini_options]`, `check-full.py` test and duplication stages |
| `SLOT_ASSERT_CALL_PREFIX` | Call-name prefix counted as an assertion by `guard/test-no-assertion` | Target tech lead | `boundaries.json` `assert_call_prefixes`, §5 rule |
| `SLOT_QUERY_CALL_NAME` | Data-access call name audited inside loops | Target architect | `boundaries.json` `query_call_names`, §5 rule |
| `SLOT_QUERY_BUDGET_ID`, `SLOT_QUERY_BUDGET_MAX` | Statement budget id and ceiling for scaling tests (§11) | Target tech lead | `boundaries.json` `performance.queryBudgets` |
| `SLOT_FINGERPRINT_MIN_N`, `SLOT_QUERY_FINGERPRINT_BASELINE`, `SLOT_FINGERPRINT_ALLOWLIST_GLOB`, `SLOT_FINGERPRINT_CALLER`, `SLOT_FINGERPRINT_SQL`, `SLOT_FINGERPRINT_MAX` | Fingerprint group minimum, baseline path and caller allowlist globs; baseline entry key parts and ceiling | Target tech lead | `boundaries.json` `performance.fingerprint*`, baseline template, §11 scan |
| `SLOT_HARNESS_SCRIPT_PATH` | Absolute or project-relative hook command path | Target tech lead | Agent hook snippet |
| `SLOT_RULE_ID`, `SLOT_PATH`, `SLOT_REASON_ONE_SENTENCE`, `SLOT_OWNER`, `SLOT_REVIEW_DATE` | Exemption registry fields | Target tech lead per entry | §9 registry, `guard/no-suppression-comment` |
| Audience/realm names | Layer module names per audience | Target domain owner | §6 layer contracts |
| Audit API name | Function/module name | Target domain owner | §5 custom rule slot |
| Error type and writer names | Type and function names | Target domain owner | §5 custom rule slot, Ruff pattern rules |
| Clock API name | Module name | Target domain owner | §5 custom rule slot (direct time-source calls) |
| Money type name | Type name and arithmetic rule | Target domain owner | `guard/no-float-for-money` module scope |
| Naming vocabulary terms | Approved term list | Target domain owner | §7 structure stage |

Template-local placeholders bound at install time: `SLOT_GENERATED_GLOB` and `SLOT_EXCLUDE_GLOB` follow the generated/exclusion glob semantics of the §7 row; `SLOT_VULTURE_MIN_CONFIDENCE` is the numeric Vulture confidence chosen by the target tech lead; `SLOT_SEED_DIR` names the seed exclusion directory in `boundaries.json`; inventory placeholders `SLOT_CUSTOM_RULE_ID` and `SLOT_STATUS` take one row value each at doc authoring time; checker test path labels `SLOT_SAMPLE_PATH`, `SLOT_SERVICE_PATH`, `SLOT_MONEY_PATH`, and `SLOT_OTHER_PATH` are example path strings consumed by `test_guardcheck.py` snippet cases. Seed fixture identifiers (`SLOT_SEED_STRING_VALUE`, `SLOT_SEED_BRANCH_TEXT`, `SLOT_LOW_SYMBOL`, `SLOT_MID_SYMBOL`, and the `SLOT_SEED_*` / `SLOT_PROBE_*` families) are inert example labels inside fixtures and may stay literal in the copied seed.

Excluded example values — never copied as defaults: evidence-repo layer names from the TypeScript and Go profiles, evidence baseline numbers, evidence exemption entries, TypeScript realm names and Go package paths. Mechanism shapes and verified tool facts only.

## 14. Known limits

| Limit | Affected mechanism | Status |
| --- | --- | --- |
| Dynamic import and `getattr` bypass: imports formed at runtime (`importlib.import_module` with a computed name, `getattr(module, name)`) are invisible to static layer contracts | §6 import-linter layers | `partial` |
| Import cycles are only statically detectable: a runtime-only cycle through dynamic imports evades the contract check | §6 layers/independence contracts | `partial` |
| Type-only import convention is unenforced: annotations importing heavy modules at runtime stay invisible to the boundary verdict | §6 contracts, §4 Ruff import rules | `partial` |
| Un-awaited coroutines (`asyncio` tasks created and dropped) are flagged by type checking only for annotated shapes; dynamically produced tasks escape | §4 mypy stage | `partial` |
| `match` exhaustiveness has no stock rule in the verified set | §4 stock selection | `not-applicable` unless a rung-3 rule is authored and recorded |
| Linkage completeness (every declared entry point present in the built artifact) has no Python analogue in the verified set | §7 whole-repo stages | `not-applicable` |
| Float-for-money enforcement covers declared money modules only; arithmetic in undeclared modules escapes the `guard/` rule scope | §5 `guard/no-float-for-money` | `partial` |
| Frontend guards (component structure, styling rules from the TypeScript profile) have no target in a Python tree — backend-only scope (§1); frontend needs route to the TypeScript profile frontend surface | §15 inventory rows | `not-applicable` |
| Duplication is enforced by the selected stock tool (§2, §7); while the rung-2 fallback script is the selected mechanism, its token-hashing clones can be evaded by identifier renaming unless the script's insensitive mode is configured | §7 duplication stage | Enforced with the stock tool; `partial` only under the `script` fallback |
| Bandit is pattern-based per-code SAST with a slow release cadence (§2); dataflow-deep flaws and framework-specific shapes need the Semgrep/CodeQL slot (§15) | §7 SAST stage, §10 `check-full` | `partial` |
| Secret scanning depends on gitleaks rulesets matching the target's credential shapes; a shape outside the default rules plus the target allowlist escapes detection | §7 secret stage | `partial` |
| Ruff honours used `noqa` suppressions; the ban completes at rung 3 (`guard/no-suppression-comment`) | §9 | `partial` base, enforced by the rung-3 rule where adopted |
| `guard/test-no-assertion` recognises assertions by name prefix in the test body only; a test whose assertions live in a helper defined elsewhere (or behind `getattr`) reads as assertion-less | §5 test rules | `partial`; recorded assert prefixes are the tuning surface, suppression comments are not |
| `guard/no-query-in-loop` sees loop nesting plus configured call names only; a query hidden in a helper called from the loop, or a lazy collection access with no call syntax at all (`for row in order.items`), is invisible statically | §5 rule, §7 audit | `partial`; the §11 scaling query-count tests are the compensating layer and lazy-raise test sessions surface lazy loads at runtime |
| Fingerprint normalisation is regex-based, not a SQL parse: quoted literals containing escapes, `IN` lists mixing params and literals, and dialect-specific quoting can split one shape into two fingerprints or merge two shapes into one | §11 fingerprint scan | `partial`; the baseline key is (caller, fingerprint), so a split shape shows up as a new-key finding to adjudicate, never a silent pass |
| Hook-only enforcement when no CI provider is selected: `--no-verify` bypasses local hooks | §10 | Named limit; pre-push full gate remains the top gate |
| Offline pip-audit or shallow clone without the lockfile | §10 `check-full` | Gate fails with a named cause under `--strict`; never a silent pass |

Partial honesty rule: every `partial` row names its mechanism in the inventory (§15) with status `partial`. A rule with a limit row never carries status `enforced` without qualification.

## 15. Docs generated for target project

Generated doc: `docs/lint-inventory.md` in the target project (template `templates/docs/lint-inventory.md.tmpl`). Evidence shape: the TypeScript `scripts/README.md` inventory and the Go `docs/lint-rule-matrix.md` matrix.

Columns: rule | class (taxonomy rung 1/2/3 plus tool) | enforced-by (config key, contract name, checker rule id, or script path) | entrypoint (edit-loop, fast, full) | status.

Status labels:

| Label | Definition |
| --- | --- |
| `enforced` | A gate fails on violation, proven by a §12 seed |
| `partial` | Enforcement exists with a named gap from §14 |
| `prose-only` | Guidance text only; no gate |
| `not-applicable` | The rule class has no target in this project |
| `deferred` | Adopted later with a trigger named in the doc |
| `open` | Gap accepted with an owner; no enforcement |

Deferred items (adopt when the trigger fires, then move the row to its mechanism section):

| Item | Trigger |
| --- | --- |
| Semgrep or CodeQL deep SAST (§2 rejected row) | The owner supplies a Semgrep ruleset, or the target adopts GitHub code scanning; Bandit plus the Ruff `S` subset is the stock mechanism until then |
| License/SBOM gate over Python dependencies | The owner publishes an SPDX allow/deny policy for the target; no Python license tool was verified in the 0.3.0 batch |
| Astral `ty` as the type checker | `ty` reaches a stable, non-breaking diagnostic contract; mypy remains stock (§2) until then |
| pytest-tidy test-smell plugin (§2 rejected row) | The plugin leaves beta with a stable release; adoption then follows the §15 graduation rule against the shipped `guardcheck` test rules |
| Patch (changed-lines) coverage gate | The owner sets a patch-coverage threshold; the gate then runs a diff-cover-class report over the change in `check-full` (full-tree floors in §8 remain the always-on mechanism) |
| Mutation testing (mutmut-class, nightly) | A core module is nominated by the owner for a mutation-score baseline; the score ratchets from its first measured value, nightly only, never in `check-fast` |
| Per-test fail-slow duration gate | A durations baseline exists from `--durations` runs on the target machine class; the gate then compares per-test durations against it (§11) |
| Unused-eager-loading detection (Bullet-style association tracking) | A spike proves the ORM's loader/access events can distinguish preloaded-but-never-accessed relationships for the target's stack (SQLAlchemy loader events or Django prefetch tracking); until then only the missing-eager direction is guarded (lazy-raise sessions, §11) |

Generation method: hand-written table maintained with every rule change, derived from `pyproject.toml` guard tables, `boundaries.json`, `.jscpd.json`, `.gitleaks.toml`, and the `guardcheck` registry. Rung decisions (§4) are recorded per custom rule with their rung 1–2 insufficiency notes (§5). A graduation rule applies as in the TypeScript profile: a rung-3 rule graduates to stock only when the stock rule reports every finding the custom rule reports, proven by the §12 seed pair.
