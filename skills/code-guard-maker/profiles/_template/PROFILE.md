# <Language> Profile

Replace `<Language>` with the language name. Keep every heading in order.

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

## 5. Custom rule mechanism

*Name the extension point and the single registration file.*
*State authoring requirements: fix hint mandatory, test beside rule, rule id naming.*

## 6. Import/module boundaries

*Name layers, allowed import direction, and the single-source data file.*
*Name the enforcement mechanism and violation message format.*

## 7. Whole-repo mechanisms

*Name structure audit, naming vocabulary check, generated-drift gate, dead-code gate, duplication gate.*
*Give one command and one data-file threshold key per mechanism.*

## 8. Size/coverage ratchets

*Name size and complexity thresholds by data-file key.*
*Name baseline path with shrink-only update rule, coverage floors, and the new-package floor rule.*

## 9. Exemptions

*Name registry path and entry fields: rule, path, reason, owner, expiry.*
*State the suppression-comment ban, list-exemptions command, and stale entry failure behaviour.*

## 10. Enforcement wiring

*Name `lint-edited-file`, `check-fast`, and `check-full` entrypoints with scope and exit codes.*
*Name git hooks, agent post-edit hook stdin JSON shape with exit 2 and output cap, and CI behaviour.*

## 11. Self-tests of guards

*Name test location rule (test beside rule) and runner command.*
*List covered mechanisms: custom rules, boundary checker, ratchet refusal, registry stale check.*

## 12. Seed verification recipe

*Give the seed table: seed file, expected rule, command, expected exit or finding signature.*
*Add clean-tree pass step, false-positive probe list, and seed removal step.*

## 13. Domain slots

*List slots: name, value type, target owner, consuming rule or config.*
*Bind template placeholders to slots. List excluded example values.*

## 14. Known limits

*List partial enforcement per rule id, tool limits, and environment limits with fail behaviour per limit.*

## 15. Docs generated for target project

*Name the rule inventory doc path, columns (rule, enforced-by, entrypoint, status label), label definitions, and generation method.*
