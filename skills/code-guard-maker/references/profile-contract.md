# Profile Contract

A profile is a directory `profiles/<lang>/` with `PROFILE.md`, `templates/`, `seeds/`.
`PROFILE.md` carries the 15 sections below in this order. Headings match exactly.
Each section carries required content, evidence, and anti-patterns.

Evidence standard for every section: a named file path in the profile, a named command, or a named target-project artifact. A claim without a witness fails the contract.

## 1. Detection

Required content:

- Detection signals: file names whose presence selects the profile.
- Signal combinations for monorepo targets.
- Priority rule when two profiles match one target.
- Surface declaration: which surfaces the profile serves (for example TypeScript: shared always, backend and frontend by target declaration in guard-data; Go and Python: backend-only). Every template, rule, and seed declares its surface applicability in §3 and §12.

Evidence: signal list checked against a sample tree path per signal.

Anti-patterns:

- A signal naming a domain package instead of a language marker.
- Detection by prose description with no file witness.

## 2. Canonical toolchain

Required content:

- Formatter name, version pin method, check command, fix command.
- Stock linter name, version pin method, config file name.
- Type-aware gate or typecheck gate name and command, or an explicit none with reason.
- Custom rule host mechanism name.
- Test runner for guard self-tests.
- Docs-verify log: source consulted per toolchain choice, date, tool name.

Evidence: each choice links a docs source consulted at profile build time. The log records the consultation.

Anti-patterns:

- A version with no pin method.
- A toolchain choice with no docs source in the log.
- A config file copied from an example project with example values intact.

## 3. Config templates

Required content:

- Template inventory table: template file, target path, strip-suffix rule.
- Surface column: every inventory row tags its template `shared`, `backend`, or `frontend` (profiles with a single surface tag every row with that surface). A stage gated on an absent surface prints a `SKIP ... (no <surface> surface)` line and passes; shared stages always run.
- Placeholder catalogue: every placeholder name in templates and its source of value.
- Rendering rule: copy-then-strip, or generator command when a generator writes the config.

Evidence: inventory rows match files in `templates/`. The templates README format applies.

Anti-patterns:

- A live linter config committed at skill root or inside the profile with an active name.
- A template with a threshold number hard-coded in prose or config text.
- A placeholder with no named value source.

## 4. Stock rule selection

Required content:

- Default-off statement: stock rules ship disabled.
- Enable list: one row per enabled rule with reason.
- Settings per rule: thresholds reference the single-source data file by key.
- Rung 2.5 statement: the declarative pattern-rule mechanism (ast-grep class) the profile offers between scripts and custom rules, and the capability boundary (no types, scope, cross-file definitions, or control flow) that keeps rules needing those at rung 3.
- Rule classes left off with reason, including noisy linters verified as not-default and heavyweight machinery (mutation testing, deep SAST) held as opt-in slots.

Evidence: enable list checked against the template config. Every enabled rule appears in the config.

Anti-patterns:

- A preset profile enabled wholesale with no per-rule row.
- A threshold copied into prose and config alike.
- An enabled rule with no reason.

## 5. Custom rule mechanism

Required content:

- Extension point name: plugin, analyzer, or equivalent host.
- Registration point: the single file listing every custom rule.
- Rule authoring requirements: fix hint mandatory, test beside rule, rule id naming.
- Output contract: rule id, file, line, message, fix hint.
- Rung 2.5 boundary: which shapes the profile routes to declarative pattern rules instead, recorded per rule in the three-line justification.

Evidence: one worked rule with test file path. Registration file path.

Anti-patterns:

- A custom rule with no test beside the rule.
- A custom rule with no fix hint.
- Registration scattered across config files.

## 6. Import/module boundaries

Required content:

- Layer model: layer names and allowed import direction.
- Data home: the single-source data file holding layer and import rules.
- Enforcement mechanism: stock import plugin, config pattern list, or custom rule.
- Resolved-graph mechanism: the whole-tree tool that resolves aliases, re-exports, and cycles (command, config source in the data file, `check-full` placement), or the recorded reason the profile has none. One resolved-graph tool per target.
- Violation message format.

Evidence: data file path, enforcement file path, one allowed and one forbidden import pair.

Anti-patterns:

- Layer rules written only in prose.
- Import rules duplicated into several config files.
- A boundary rule with no seed in section 12.

## 7. Whole-repo mechanisms

Required content:

- Structure audit: directory and file-shape rules.
- Naming vocabulary check: vocabulary file path and checker command.
- Generated-drift gate: regeneration to a temp tree and diff command.
- Dead-code gate: tool, scope, command.
- Duplication gate: tool, threshold key in the data file, command.
- Secret scanning: scanner tool, staged command (`check-fast` scope), committed-tree command (`check-full` scope), config template path, allowlist binding to section 9.
- Flag-gated optional stages: each stage's data-file flag key, enabling command slot, and SKIP line text when disabled. A profile with no flag-gated stage states so explicitly.
- Performance audit mechanisms: DOM-environment necessity and shared-worker isolation audit (command, data keys), query-in-loop pattern audit (call-name source, command), or the explicit statement that the profile has none. Each names its heuristic limit and its compensating runtime test shape.

Evidence: one command per mechanism. Data file keys for every threshold.

Anti-patterns:

- A generated-drift gate comparing against a stale committed copy instead of regeneration.
- A duplication threshold with no data-file key.
- A mechanism with a prose description and no command.

## 8. Size/coverage ratchets

Required content:

- Size and complexity thresholds: data file keys, checker command.
- Baseline file path and shrink-only update rule.
- Coverage floors: data file keys and checker command.
- New-package floor rule.

Evidence: data file path, baseline path, checker command per ratchet.

Anti-patterns:

- A baseline grown by hand edit with no policy check in the update command.
- A coverage floor lowered in a config edit with no data-file change record.
- A threshold number repeated in docs prose.

## 9. Exemptions

Required content:

- Registry file path and entry fields: rule, path, reason, owner, expiry.
- Suppression-comment ban statement, covering every directive dialect the profile's tools honour (including security-scanner inline directives such as `# nosec` where applicable).
- Scanner allowlist binding: every scanner-side allowlist or skip entry (secret scanning, SAST skips, spelling dictionaries) requires a matching registry entry.
- List-exemptions command.
- Stale and expired entry failure behaviour.

Evidence: registry path, command, failure mode per stale class.

Anti-patterns:

- An inline suppression comment accepted by a template config.
- An exemption entry with no owner or no expiry.
- A registry with no list command.

## 10. Enforcement wiring

Required content:

- `lint-edited-file` entrypoint: inputs, scope, exit codes, output cap.
- `check-fast` entrypoint: scope, trigger, exit codes.
- `check-full` entrypoint: scope, trigger, exit codes.
- Git hooks: pre-commit calls `check-fast`, pre-push calls `check-full`.
- Agent post-edit hook: stdin JSON shape, edited-file lint call, exit 2 on findings, output cap.
- AI workflow instructions: canonical instruction home (default `AGENTS.md`), per-harness files and forms ([ai-workflow.md](ai-workflow.md)), managed-block marker pair, template path, slot sources (data file + inventory), and the regeneration triggers. The block carries no threshold numbers in prose and preserves all content outside the markers.
- Hook runner: recorded choice among native hooks, the pre-commit-compatible framework form (runner named; `prek` recommended for new projects), lefthook, or husky+lint-staged. The runner never changes entrypoint names or verdicts.
- CI: provider question, default none, CI calls `check-full` with the same command. When GitHub is selected: workflow-guard job (actionlint + zizmor class) over `.github/workflows`, every action reference pinned by full commit SHA, Dependabot `github-actions` cooldown configuration. PR annotation (reviewdog class, `added` filter mode) is presentation only when adopted, recorded in the inventory.

Evidence: entrypoint file paths, hook file paths, one sample stdin JSON record.

Stage table (required deliverable, filled per stage in the generated project):

| Stage | Scope (staged-files \| changed-packages \| full-repo) | Placement (edit-loop \| commit hook \| push hook/CI) | Budget (ms, from speedBudgets slots) | Measured (ms, cold run on target) |

Rules:

- The commit hook may contain a full-repo stage only when its measured duration on the target repo fits the commit budget, recorded in the table. Otherwise the stage moves to push placement or narrows to staged/changed scope.
- Push hook placement is full-repo by definition. Network-dependent stages never enter the commit path.
- Budgets are project slots (starting-point suggestions only; the project measures its own repo). A stage that blows its budget in the same build gets a placement/scope fix (staged scoping, changed-package restriction, batching, caching, parallelism, HEAD-diffing, fail-fast, timeouts, pinned binaries) before the build is claimed done — a slow commit hook is a halt condition.
- Templates print per-stage durations: commit-path templates fail when a stage exceeds its budget; push-path templates warn against the push budget.

Anti-patterns:

- A hook calling a tool directly instead of the entrypoint.
- Different rule sets per speed.
- A CI config duplicating commands instead of calling `check-full`.
- A silent pass path for a missing tool, missing sibling repo, offline source, or shallow clone.

## 11. Self-tests of guards

Required content:

- Test location rule: test beside rule for custom rules.
- Runner command for guard tests.
- Covered mechanisms: custom rules, boundary checker, ratchet update refusal, registry stale check, scanner allowlist config, flag-gated stage skip/enable behaviour, AI-workflow managed-block regeneration (idempotent, outside-marker content preserved).
- Test-script guards: the test-smell shapes enforced for the profile's runner(s) (assertion-less, duplicate/focused/disabled titles, tautological assertions, fixed sleeps), which stock plugin covers which shape, and the rung-2/rung-3 compensations for runners stock plugins cannot analyse.
- Test-cost and query-performance shapes: environment-necessity/isolation audit behaviour, scaling statement-count test pattern, and query fingerprint sweep (capture point per ORM, caller selection, baseline path, shrink-only update rule), each with named partial limits.

Evidence: test file paths per mechanism, runner command.

Anti-patterns:

- A guard mechanism with no test and no seed.
- Guard tests placed inside application test scope without exclusion.

## 12. Seed verification recipe

Required content:

- Seed table format: seed file, expected rule, command, expected exit or finding signature.
- Clean-tree pass step.
- False-positive probe list: valid pattern, file, expected clean exit.
- Seed removal step per seed.
- Secret-scanning seed: target-planted dummy credential in the temp copy only. No credential-shaped fixture ships in the skill repo.

Evidence: seed table rows match files in `seeds/`.

Anti-patterns:

- A seed with no expected signature.
- A seed left in application scope after verification.
- A domain value baked into a seed fixture as an enforced example.

## 13. Domain slots

Required content:

- Slot catalogue for the language: slot name, type of value, owner in target project, consuming rule or config.
- Placeholder names in templates bound to slots.
- Explicit exclusion list: values from example projects never copied.

Evidence: slot table rows match template placeholders.

Anti-patterns:

- An invented domain value presented as a default.
- A copied realm, audience, or API value from an example project.
- A slot with no consuming rule.

## 14. Known limits

Required content:

- Partial labels: rule parts with partial enforcement, named per rule.
- Tool limits: parser limits, scope limits, ordering limits.
- Environment limits: offline behaviour, shallow-clone behaviour, missing-tool behaviour. Each limit states fail behaviour.
- Deferred mechanisms with reason.

Evidence: each limit names the affected rule id or mechanism.

Anti-patterns:

- A Partial rule labelled enforced.
- A limit described without its fail behaviour.
- A measurement of an example project presented as a profile fact.

## 15. Docs generated for target project

Required content:

- Rule inventory doc path in the target project.
- Inventory columns: rule id, class, enforced-by, entrypoint, status label.
- Status labels: enforced, partial, prose-only, not-applicable, deferred.
- Generation method: hand-written table or generator command.

Evidence: column list, label list, generation command or authoring rule.

Anti-patterns:

- A prose-only rule listed as enforced.
- An inventory with no enforced-by column.
- A status label with no definition in the profile.

## Contract checklist

- 15 sections present in order with exact headings.
- Every section carries a witness: path, command, or table row.
- Every template placeholder binds to a section 13 slot or a section 3 source.
- Every custom rule in section 5 has a test in section 11 and a seed in section 12.
- Every threshold in sections 4, 7, 8 names a data-file key.
- Section 14 labels every partial enforcement.
- Flag-gated stages print a SKIP line when disabled and fail with a named cause when enabled but unrunnable; no stage passes silently in either state.
- AI instruction files for the selected harnesses each carry exactly one managed guard block, regenerated from current data/inventory inputs; no threshold number appears in block prose.
