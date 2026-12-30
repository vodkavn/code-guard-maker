# Rule Taxonomy

Twenty guard classes. Each class: purpose, mechanism options, enforcement point, witness instance paths (TypeScript and Go evidence paths; profile template paths for classes 15–20). The classes double as the derivation checklist for an uncovered stack: map each class to that stack's mechanism or label it not-applicable/deferred with a reason (see [adding-a-language.md](adding-a-language.md)).
Instance paths name evidence examples in `product` and `product-backend`. Paths are witnesses, not values to copy. Classes 15–20 cite profile template paths because no evidence repo carries those mechanisms yet.

## 1. Formatter gate

- Purpose: format drift fails a gate before review.
- Mechanism options: formatter check mode in the fast gate; formatter fix command for authors.
- Enforced at: `check-fast`.
- TS instance: `product/.oxfmtrc.json` with the formatter check in the pre-commit chain.
- Go instance: `product-backend/.golangci.yml` formatter settings for `gofumpt` and `gci`.

## 2. Stock lint, default off, explicit on

- Purpose: rule set stays auditable. Every enabled rule carries a reason.
- Mechanism options: linter config with all rules off, then an explicit enable list with settings.
- Enforced at: all three entrypoints.
- TS instance: `product/.oxlintrc.json`, base rules with per-override settings.
- Go instance: `product-backend/.golangci.yml`, `default: none` with an explicit linter list.

## 3. Type-aware / typecheck gate

- Purpose: type errors and type-aware findings fail the fast gate.
- Mechanism options: type-aware linter config; per-project typecheck commands in the staged lint chain.
- Enforced at: `check-fast` for staged scope, `check-full` for whole tree.
- TS instance: `product/.oxlintrc.json` type-aware configuration plus per-project `tsc` runs in lint-staged.
- Go instance: `product-backend/.golangci.yml` typecheck lint settings in the stock linter config.

## 4. Custom AST rules with fix hint and test beside rule

- Purpose: project-shape rules a stock linter cannot express.
- Mechanism options: plugin host with a rule adapter and shared finder helpers; analyzer registration in one central file. Rung 2.5 between scripts and custom rules: declarative pattern rules over the concrete syntax tree (ast-grep YAML with `sg test` fixtures), used only where no types, scope, cross-file definitions, or control flow are needed.
- Enforced at: all three entrypoints through the stock linter or vet tool.
- TS instance: `product/scripts/oxlint-plugin/` with one rule file and one test file per rule.
- Go instance: `product-backend/tools/erplint/` analyzers registered centrally, run through `go vet -vettool`.

## 5. Forbidden patterns in config before an analyzer

- Purpose: ban a call, import, or pattern by configuration. An analyzer earns its place only where config cannot express the rule.
- Mechanism options: forbidden-call and forbidden-import pattern lists in linter config; depguard-style package patterns.
- Enforced at: all three entrypoints.
- TS instance: `product/.oxlintrc.json` import and call restriction settings.
- Go instance: `product-backend/.golangci.yml` `forbidigo` and `depguard` settings.

## 6. Import/module boundaries from single-source data

- Purpose: layer direction and package reachability enforced from one data file.
- Mechanism options: data file holding layers and allowed edges; checker script or custom rule reading the data file; whole-repo import graph audit; a resolved-graph tool (dependency-cruiser class) resolving aliases, re-exports, and cycles, configured from the same data file.
- Enforced at: `check-fast` per changed package, `check-full` whole repo.
- TS instance: `product/scripts/consistency/` whole-repo import graph checks.
- Go instance: `product-backend/tools/layout.json` as the single source for layers, import rules, and exemptions.

## 7. Whole-repo structure, naming, generated drift, dead code, duplication

- Purpose: invariants no single file exhibits: shape, vocabulary, generated freshness, unused code, copied blocks.
- Mechanism options: structure audit script; vocabulary file plus checker; regenerate-to-temp plus diff gate; dead-code tool; duplication tool with a data-file threshold.
- Enforced at: `check-full`; generated-drift also at `check-fast` when generated paths change.
- TS instance: `product/scripts/structure/`, `product/scripts/residue/` gates at pre-push.
- Go instance: `product-backend/tools/repogate/` whole-repo gates; generated-drift by regeneration and diff.

## 8. Size/complexity and coverage ratchets

- Purpose: file size, complexity, parameters, depth, import count, and coverage move one direction only.
- Mechanism options: threshold JSON read by a checker; shrink-only baseline files; coverage floor files with a never-lower update rule.
- Enforced at: `check-fast` for changed files, `check-full` whole repo.
- TS instance: `product/scripts/size/` thresholds with shrink-only baselines; `product/scripts/baselines/`.
- Go instance: `product-backend/tools/coverage-floors.json`; size baseline failing on growth in `product-backend/tools/`.

## 9. Security advisories, lockfile based, no silent pass

- Purpose: known-vulnerable dependencies fail a gate from lockfile data.
- Mechanism options: advisory scanner over the lockfile; offline mirror option named in the profile; a cross-language scanner (osv-scanner class) over every lockfile in a multi-language target, ratcheted through the exemptions registry so scanner noise stays auditable.
- Enforced at: `check-full`. An unavailable advisory source fails or blocks. Never passes silently.
- TS instance: `product/scripts/security/` advisory checks.
- Go instance: `product-backend/tools/govulncheck.mod` pinned scanner module.

## 10. Test-quality guards

- Purpose: tests carry size limits, tier markers, and coverage floors with expiring exceptions.
- Mechanism options: test-body and test-size rules; assertion-less (expect-expect class), duplicate-title, focused-test, disabled-test-debt, and nesting rules; tautological-assertion and fixed-sleep patterns; coverage floor checker; expiring exception registry entries. Stock linter test plugins are blind to some runners (node:test, pytest assertion presence); profile §11 notes name the compensating rung-2/rung-3 shapes per runner.
- Enforced at: `check-fast` for changed tests, `check-full` whole repo.
- TS instance: `product/scripts/test-quality/` coverage floors with expiring exceptions.
- Go instance: `product-backend/tools/` test guard analyzers and coverage floor checker.

## 11. Exemptions registry

- Purpose: one auditable escape path replaces inline suppression comments.
- Mechanism options: registry file with rule, path, reason, owner, expiry; list command; stale check in the full gate.
- Enforced at: `check-full` for stale and expired entries; `check-fast` for changed entries.
- TS instance: `product/scripts/ratchet/` baseline and exemption handling.
- Go instance: `product-backend/tools/layout.json` exemption entries with reason fields.

## 12. Three-speed wiring

- Purpose: feedback at edit time, commit time, and push or CI time, with one rule set.
- Mechanism options: edited-file script with exit 2 and capped output; fast and full entrypoints; git hooks calling entrypoints; agent post-edit hook on stdin JSON. Hook runner (native hooks, pre-commit/prek framework form, lefthook, husky+lint-staged) is a recorded discover choice that never changes the entrypoints.
- Enforced at: entrypoints themselves.
- TS instance: `product` husky pre-commit chain and Claude PostToolUse edit-loop hook.
- Go instance: `product-backend/scripts/lint-edited-file.sh`; `product-backend/.githooks/pre-commit` and `pre-push`.

## 13. Guard self-tests and seeds

- Purpose: guards prove enforcement on planted violations and stay clean on valid patterns.
- Mechanism options: test beside each custom rule; seed fixtures with expected rule and signature; planted-fault runs; false-positive probes.
- Enforced at: guard test run in `check-full`; seed runs in the maker verification phase.
- TS instance: `product/scripts/oxlint-plugin/*.test.mjs` beside each rule file.
- Go instance: `product-backend/tools/plant/` planted-fault fixtures.

## 14. Docs inventory

- Purpose: one table states rule, enforcement, entrypoint, and honest status per rule.
- Mechanism options: committed inventory doc generated from configs, or hand-written table under contract section 15.
- Enforced at: `check-full` drift check when generated.
- TS instance: `product/scripts/README.md` rule inventory with status columns.
- Go instance: `product-backend/docs/lint-rule-matrix.md` with enforced, partial, and deferred status labels.

## 15. Secret scanning

- Purpose: credential-shaped content never reaches a commit or the committed tree.
- Mechanism options: gitleaks-class scanner with default rulesets; staged scan at commit scope; committed-tree scan at full scope; allowlist paths bound to exemptions-registry entries (class 11); live-verification scanners (trufflehog class, AGPL) only as an opt-in deep CI scan with the licence named in the inventory.
- Enforced at: `check-fast` (staged), `check-full` (committed tree).
- TS instance: `skills/code-guard-maker/profiles/typescript/templates/.gitleaks.toml.tmpl` with the `secrets` stages in `templates/check-fast.mjs.tmpl` and `templates/check-full.mjs.tmpl`.
- Go instance: `skills/code-guard-maker/profiles/go/templates/.gitleaks.toml.tmpl` with the `secrets-fast`/`secrets` Makefile targets.
- Python instance: `skills/code-guard-maker/profiles/python/templates/.gitleaks.toml.tmpl` with the `secrets` stages in `templates/check-fast.py.tmpl` and `templates/check-full.py.tmpl`.

## 16. Hook runner, CI presentation, and workflow guard

- Purpose: findings reach authors where they work (hook, PR comment) without forking the verdict, and the CI configuration the guard system itself generates is guarded too.
- Mechanism options: hook runner choice recorded at discover (native hooks; pre-commit-compatible config run by `prek` for new projects or `lefthook` when already present; husky+lint-staged in TypeScript-pure targets); reviewdog-class PR annotation in `added` filter mode as presentation only; actionlint plus zizmor-class workflow audit over `.github/workflows` when GitHub is selected; every generated action reference pinned by full commit SHA with a Dependabot `github-actions` cooldown configuration.
- Enforced at: wiring layer (hooks, CI jobs); never a substitute for entrypoint verdicts.
- TS instance: `skills/code-guard-maker/profiles/typescript/templates/ci/github-check.yml.tmpl` workflow-guard job.
- Go instance: `skills/code-guard-maker/profiles/go/templates/ci/github-check.yml.tmpl` workflow-guard job.
- Python instance: `skills/code-guard-maker/profiles/python/templates/ci/github-check.yml.tmpl` workflow-guard job.

## 17. Docs-surface lint and flag-gated optional stages

- Purpose: documentation trees and target-specific surfaces (publishing, monorepo consistency, type coverage) get gates only when the target actually has those surfaces, selected by data-file flags instead of profile-wide mandates.
- Mechanism options: typos-class spelling and markdownlint-class checks over docs trees; publint plus arethetypeswrong-class package checks over the packed tarball; sherif/syncpack-class monorepo version checks; type-coverage ratchet from a measured starting value. Each stage is flag-gated in the single-source data file, prints a SKIP line when disabled, and fails with a named cause when enabled but unrunnable.
- Enforced at: `check-full` only.
- TS instance: `skills/code-guard-maker/profiles/typescript/templates/.typos.toml.tmpl` and the flag stages in `templates/check-full.mjs.tmpl`.
- Go instance: none by default (backend-only scope); Go targets enable only the stages their stack records, per the Go profile §7.

## 18. Test execution cost (environment necessity, isolation, duration)

- Purpose: test suites stay fast by construction — expensive per-file environments (DOM emulation) only where a file touches the APIs those environments provide, and shared-worker state mutation isolated by declaration, not by accident.
- Mechanism options: node/default environment with per-file or per-project opt-in (docblock pragma or filename-suffix routing); an audit script flagging DOM-environment files with no DOM-API use and fake-timer use in shared-environment files; per-package duration-share judging (`judge-tests` class); per-file duration budgets against shrink-only baselines as a deferred, trigger-gated stage.
- Enforced at: `check-full` (audit and judging); duration budgets only when their trigger fires.
- TS instance: `skills/code-guard-maker/profiles/typescript/templates/scripts/test-quality/check-test-cost.mjs.tmpl`.
- Go instance: `skills/code-guard-maker/profiles/go/templates/scripts/judge-tests.sh.tmpl` (duration-share, cache, zero-test judging).

## 19. Query performance (N+1 shapes, eager/lazy exposure, statement budgets)

- Purpose: per-row data access (N+1) is caught early — by a static tripwire where possible and by scaling statement-count tests where static shapes cannot see (helpers, lazy collections).
- Mechanism options: query-in-loop audit over configured call names (rung-2 script or gate); scaling tests asserting flat statement counts between small and large fixtures through a counting fake or ORM query events; a fingerprint sweep grouping recorded statements by (first application caller, normalised SQL) against a shrink-only baseline (the Prosopite pattern: fingerprint plus call-stack grouping, captured at the ORM's query event/tracer hook); lazy-raise modes enabled inside test sessions so lazy loads fail at the access site; per-route statement budgets in the single-source data file, raised only by recorded data edits. Association-tracking detectors (Bullet pattern) stay ORM-specific: profiles record them deferred or not-applicable per stack rather than generalising.
- Enforced at: `check-full` (audit stage and the target's own db-tier tests).
- TS instance: `skills/code-guard-maker/profiles/typescript/templates/scripts/performance/check-query-patterns.mjs.tmpl`.
- Go instance: `skills/code-guard-maker/profiles/go/templates/repogate/gates/queryloop.go.tmpl`.

## 20. Agent-facing workflow instructions

- Purpose: agents working in the target project know the guard standards before their first edit — entrypoints, layer data, bans, and the commit/push loops — instead of learning them from a failed commit and looping through fix rounds.
- Mechanism options: a managed block (marker-delimited, regenerable) in the target's agent instruction files (`AGENTS.md` canonical; per-harness adapters for Claude Code, Cursor, Copilot per [ai-workflow.md](ai-workflow.md)), generated from the single-source data file and the rule inventory; no threshold numbers in prose. The post-edit hook stays the reactive safety net (class 12); this class is the proactive layer.
- Enforced at: maker sync during generate/verify (idempotent regeneration, marker presence, content outside markers preserved); the gates themselves remain the verdict.
- TS instance: `skills/code-guard-maker/profiles/typescript/templates/ai/AGENTS.md.tmpl`.
- Go instance: `skills/code-guard-maker/profiles/go/templates/ai/AGENTS.md.tmpl`.
- Python instance: `skills/code-guard-maker/profiles/python/templates/ai/AGENTS.md.tmpl`.
