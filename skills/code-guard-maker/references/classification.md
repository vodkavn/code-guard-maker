# Classification

Three classes decide where content lives.

| Class | Definition | Home |
| --- | --- | --- |
| Portable | Same mechanism works in any language profile | Core references in this skill |
| Stack-specific | Mechanism depends on language toolchain | One language profile |
| Domain slot | Value owned by the target project domain | Target project, supplied by its owner |

Rule: domain values are slots, never copied.
A profile names the slot, its type, and its consuming rule.
The target project owner supplies the value at generate time.
An example value in a profile appears only inside a clearly marked example block, never as a default.

## Portable content

- Default-off stock rule selection with an explicit enable list.
- Single-source data file for layers, thresholds, baselines, and exemptions.
- Shrink-only baselines and never-lowered floors.
- Three-speed enforcement: edit loop, fast gate, full gate, one rule set.
- Tests beside rules. Planted violations and false-positive probes as seeds.
- Exemption registry with reason, owner, expiry, and stale-fail.
- Generated-drift gate by regeneration and diff.
- Rule inventory table: rule, enforced-by, entrypoint, status label.
- No-silent-pass rule for missing tools and unavailable data sources.
- Threshold numbers in one data file. Prose carries no threshold number.

## Stack-specific content

| Area | TypeScript shape | Go shape |
| --- | --- | --- |
| Stock linter | `product/.oxlintrc.json` rules and overrides | `product-backend/.golangci.yml` explicit linter list |
| Custom rules | `product/scripts/oxlint-plugin/` plugin rules | `product-backend/tools/erplint/` analyzers via `go vet -vettool` |
| Forbidden patterns | Config import and call restrictions | `forbidigo` and `depguard` settings in `.golangci.yml` |
| Single-source data | Threshold and baseline JSON under `product/scripts/` | `product-backend/tools/layout.json` |
| Type gate | Type-aware lint config plus per-project `tsc` | Typecheck settings in the stock linter config |

A third language adds a column in its own profile. Core references stay unchanged.

## Domain slots

Slot catalogue. Each row: slot, value type, consuming mechanism.

| Slot | Value supplied by target owner | Consuming mechanism |
| --- | --- | --- |
| Audience / realm model | Audience names, data-access rule per audience | Boundary rule in profile section 6, seed in section 12 |
| Audit API | Function name and event shape | Custom rule or forbidden-pattern entry |
| Error type and writer | Error type name, writer function name | Custom rule or forbidden-pattern entry |
| Clock API | Clock source name | Forbidden-pattern entry banning direct time calls |
| Money type | Money type name and arithmetic rule | Custom rule or type gate settings |
| Persistence owner | Package names owning schema and queries | Layer data in the single-source file |
| Naming vocabulary | Approved term list per file kind | Vocabulary checker in profile section 7 |
| Generated dirs | Generator name, output paths, regeneration command | Generated-drift gate in profile section 7 |
| Sensitive-data marking | Field names or tags requiring masking | Custom rule on logging calls |
| Ticket or reference format | Regex or pattern for forbidden reference kinds | Forbidden-pattern entry |

Slot rules:

- A slot with no owner-supplied value halts generation.
- A consuming rule with no slot stays generic. The rule mechanism ships. The domain instance does not.
- Slot values live in the target project data file or config. Slots never live in this skill.
- Example projects witness mechanism shape only. Example values stay in the example repos.
