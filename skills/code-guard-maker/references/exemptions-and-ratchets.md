# Exemptions and Ratchets

## Suppression comments

Generated code carries no inline suppression comment.
Template configs disable suppression-comment directives where the toolchain supports the switch.
A suppression comment in target code fails the fast gate by a dedicated rule or config ban. The ban covers every directive dialect the profile's tools honour (linter disable comments, type-checker ignores, security-scanner inline skips such as `# nosec`).

Scanner-side allowlists are registry entries, not config conveniences: a secret-scanning allowlist path, a SAST plugin-family skip, or a spelling-dictionary addition requires a matching registry entry with reason, owner, and expiry, recorded together in the inventory. An allowlist entry with no registry entry is a stale-class defect of the registry itself.

## Exemption registry

The registry is the sole escape path.

Entry fields:

| Field | Requirement |
| --- | --- |
| rule | Rule id, exact |
| path | File or glob, exact |
| reason | One sentence naming the constraint |
| owner | Person or team accountable |
| expiry | Date. An entry past expiry fails the gate |

Registry rules:

- One entry per rule and path pair.
- No wildcard rule field. No wildcard path spanning the whole repo.
- New entry requires reason, owner, and expiry at creation time.
- The list-exemptions command prints every entry sorted by rule and path.
- `check-fast` validates changed entries. `check-full` validates every entry.

Stale classes. Each class fails `check-full`:

- Expired: expiry date reached.
- Stale: no current finding matches rule and path.
- Unused: the entry disables nothing because the finding is absent.
- Ownerless: owner field empty.
- Reasonless: reason field empty.

A stale entry removal is a registry edit. The maker never deletes an entry silently during verification. The report names the entry.

## Baselines, shrink only

A baseline records current measured values for size, complexity, or duplication metrics.

- Update command refuses growth. A new measured value above the baseline value fails the update.
- Update command refuses a new entry beyond policy. Policy lives in the single-source data file: allowed entry kinds and maximum count.
- Hand edits to a baseline file fail the full gate drift check when a checker exists, or carry the same refusal through the update command contract.
- Baseline entries carry the metric key and path. No free-text entry kind.

## Floors, never lowered

A floor records a minimum for coverage or test-quality metrics.

- Update command refuses a floor decrease.
- A floor increase is a data-file edit with the checker run attached in the change report.
- Every package carries a floor. A new package receives a floor at creation time from the profile default key in the data file.
- A package with no floor fails `check-full`.

## Escape-hatch ratchet

Escape hatches have a count budget.

- The data file holds one count key per hatch kind: registry entries, baseline entries, category-level disables.
- The checker compares the live count against the budget key.
- Budget decreases are allowed. Budget increases require a data-file edit naming the reason in the change report.
- The inventory doc lists the hatch count and budget per kind.

## Threshold singularity

Every threshold number lives in the single-source data file.
Configs reference the data file or a generated mirror produced from the data file.
Docs name the data-file key. Docs carry no threshold digit for a live rule.
A second copy of a threshold in prose is a defect. Remove the prose copy.
