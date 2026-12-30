# Rule Taxonomy

Fourteen guard classes. Each class: purpose, mechanism options, enforcement point, one TypeScript instance path, one Go instance path.
Instance paths name evidence examples in `product` and `product-backend`. Paths are witnesses, not values to copy.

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
- Mechanism options: plugin host with a rule adapter and shared finder helpers; analyzer registration in one central file.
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
- Mechanism options: data file holding layers and allowed edges; checker script or custom rule reading the data file; whole-repo import graph audit.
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
- Mechanism options: advisory scanner over the lockfile; offline mirror option named in the profile.
- Enforced at: `check-full`. An unavailable advisory source fails or blocks. Never passes silently.
- TS instance: `product/scripts/security/` advisory checks.
- Go instance: `product-backend/tools/govulncheck.mod` pinned scanner module.

## 10. Test-quality guards

- Purpose: tests carry size limits, tier markers, and coverage floors with expiring exceptions.
- Mechanism options: test-body and test-size rules; coverage floor checker; expiring exception registry entries.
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
- Mechanism options: edited-file script with exit 2 and capped output; fast and full entrypoints; git hooks calling entrypoints; agent post-edit hook on stdin JSON.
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
