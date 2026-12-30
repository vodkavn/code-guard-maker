# <Language> Profile

Replace `<Language>` with the language name. Keep every heading in order.

*Profile status: `ready` for a registry profile; `derived` for a target-local profile built at build time (references/adding-a-language.md). Record the status here and the per-class taxonomy outcome in section 15 inventory generation.*

## 1. Detection

*Write detection signals: marker files, combinations for monorepo targets, priority rule.*
*Name one witness path per signal.*

## 2. Canonical toolchain

*Write formatter, stock linter, type gate, custom rule host, and guard test runner.*
*Name version pin method and check command per tool.*
*Record the docs-verify log: source per choice, date, tool name.*

## 3. Config templates

*Write the template inventory: template file, target path, strip-suffix rule.*
*List every placeholder and its value source.*

## 4. Stock rule selection

*State default off. List every enabled rule with reason and settings.*
*Reference threshold data-file keys. Carry no threshold number in prose.*
*State the rung 2.5 declarative pattern-rule mechanism (ast-grep class) and its capability boundary, plus rule classes left off with reason (noisy linters, mutation/deep-SAST opt-ins).*

## 5. Custom rule mechanism

*Name the extension point and the single registration file, or state explicitly that no supported host exists on the pinned toolchain and name the rung ceiling with its reason.*
*State authoring requirements: fix hint mandatory, test beside rule, rule id naming.*
*State the rung 2.5 boundary: which shapes route to declarative pattern rules instead of the custom host.*

## 6. Import/module boundaries

*Name layers, allowed import direction, and the single-source data file.*
*Name the enforcement mechanism and violation message format.*
*Name the resolved-graph mechanism (alias/re-export/cycle resolution, command, check-full placement) or the recorded reason there is none. One such tool per target.*

## 7. Whole-repo mechanisms

*Name structure audit, naming vocabulary check, generated-drift gate, dead-code gate, duplication gate.*
*Give one command and one data-file threshold key per mechanism.*
*Name secret scanning: scanner, staged command, committed-tree command, config template, allowlist-to-registry binding.*
*Name every flag-gated optional stage: data-file flag key, command slot, SKIP line when disabled. State explicitly when there are none.*

## 8. Size/coverage ratchets

*Name size and complexity thresholds by data-file key.*
*Name baseline path with shrink-only update rule, coverage floors, and the new-package floor rule.*

## 9. Exemptions

*Name registry path and entry fields: rule, path, reason, owner, expiry.*
*State the suppression-comment ban (every directive dialect the tools honour), list-exemptions command, and stale entry failure behaviour.*
*State the scanner-allowlist binding: scanner-side allowlist/skip/dictionary entries require matching registry entries.*

## 10. Enforcement wiring

*Name `lint-edited-file`, `check-fast`, and `check-full` entrypoints with scope and exit codes.*
*Name git hooks, agent post-edit hook stdin JSON shape with exit 2 and output cap, and CI behaviour.*
*Name the AI-workflow sync: canonical instruction home (default `AGENTS.md`), per-harness files, managed-block markers, template path, and idempotent regeneration from the data file and inventory (references/ai-workflow.md).*
*Name the hook runner choice (entrypoints never change), the GitHub workflow-guard job with full-SHA action pins when GitHub is selected, and any PR-annotation presentation layer as non-verdict.*

## 11. Self-tests of guards

*Name test location rule (test beside rule) and runner command.*
*List covered mechanisms: custom rules, boundary checker, ratchet refusal, registry stale check.*
*Name test-smell shapes per runner, the DOM/environment-cost audit where an expensive test environment exists, and the query-performance pattern (scaling statement-count tests and/or fingerprint sweep with capture point, caller selection, and shrink-only baseline).*

## 12. Seed verification recipe

*Give the seed table: seed file, expected rule, command, expected exit or finding signature.*
*Add clean-tree pass step, false-positive probe list, and seed removal step.*
*Secret-scanning seed is target-planted in the temp copy only; no credential-shaped fixture ships.*

## 13. Domain slots

*List slots: name, value type, target owner, consuming rule or config.*
*Bind template placeholders to slots. List excluded example values.*

## 14. Known limits

*List partial enforcement per rule id, tool limits, and environment limits with fail behaviour per limit.*

## 15. Docs generated for target project

*Name the rule inventory doc path, columns (rule, enforced-by, entrypoint, status label), label definitions, and generation method.*
