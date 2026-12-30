# Adding a Language

Add one profile. Change no core file.

Two modes share this file:

- **Build-time derivation**: a maker session in a target project builds a guard system for a language or framework with no registry profile. The derived profile lives in the target project only: no skill-tree edit, no registry row.
- **Maintainer promotion**: a proven derived profile (or a hand-built one) lands in `profiles/<lang>/` with a registry row. Steps under Maintainer mode below.

## Build-time derivation (target-local profile)

The full recipe; SKILL.md states the rules, this section sequences them.

1. Classify the gap: new language, new framework on a covered language (addendum case), or new language plus framework. Record detection signals (target marker files) and, for frameworks, framework marker files, in the derived profile section 1.
2. Start the derived document: copy [../profiles/_template/PROFILE.md](../profiles/_template/PROFILE.md) into the target project (path is a discover answer; default `docs/guard-profile-<id>.md`). Addendum case: no full copy — write the addendum beside the plan and attach its rows to the language profile sections named in step 7.
3. Fill section 2 from official documentation consulted at build time: formatter, stock linter, type gate or explicit none, custom-rule host or rung fallback, test runner, advisory scanner. Log source, date, and tool per choice. Confirm each selected tool runs on the target machine before selecting it; a missing tool halts or is recorded as a pinned install step, never silently substituted. When the preferred tool for a stage is absent and the build proceeds, choose explicitly and record it: halt, a data-file flag-off that prints SKIP, or a labelled partial interim mechanism in the inventory — never a silent pass or an `enforced` claim.
4. Build the taxonomy map: one row per class in [rule-taxonomy.md](rule-taxonomy.md) — mechanism for this stack, entrypoint placement, status. Portable mechanics transfer unchanged (class 11 exemptions shape, 12 three-speed wiring, 13 seeds and probes, 14 inventory shape, 15 secret scanning, 16 hook/CI wiring). Every other class gets a stack mechanism or an explicit not-applicable/deferred label with reason.
5. Choose the shape analog by host shape, never by superficial similarity: lint plugin or analyzer host -> TypeScript/Go profile shape; no custom-rule host -> Python profile shape (rung-2 checker is the ceiling); a declarative pattern engine covering the language (ast-grep class) -> rung 2.5 available. Borrow structure only; tools, versions, rule lists, and values are re-derived and docs-verified in step 3.
6. Climb the rungs per class in order: stock config and forbidden patterns, rung-2 script, rung-2.5 pattern rules for syntax-only shapes, rung-3 custom rules only in a real host. Record the rung per custom-rule-shaped class in the section 5 justification.
7. Fill every contract section (addendum case: rows for sections 6 layers and boundaries, 7 whole-repo and framework mechanisms, 11 test shapes including the ORM capture point for the query sweep, 13 slots). Domain slots still come from the target owner. Framework-standard facts (conventional directories, generator commands) are stack facts: verify them under step 3 and record the source; a target deviation from the convention becomes a slot.
8. Generate into the target project in core-workflow section 2 order, from the derived section 3 inventory. Slot failures halt exactly as for shipped profiles.
9. Seed-verify per core-workflow section 3, unchanged. A mechanism with no seed and no probe is partial or deferred in section 14 and the inventory. Path-scoped rung-2 patterns verify by temporarily copying the seed over a file at a path the pattern scopes to (back up and restore within the step); record that method in section 12. A rung-2 checker with no beside-rule test home is tested by its seed/probe runs — record that in sections 5, 11, and 14 rather than claiming a beside-rule suite.
10. Deliver: derived profile document, taxonomy map, rule inventory headed `Profile: <id> (derived, target-local; not a registry profile)`. Promotion is a later maintainer act (Maintainer mode below), never a side effect of the target build.

Derivation anti-patterns:

- Copying a shipped profile's configs, pins, or rule lists and renaming the language.
- Inventing a custom-rule host the ecosystem does not provide, or claiming rung-3 enforcement from a rung-2 script.
- Labelling a derived profile or rule `ready`/`enforced` beyond its seed evidence.
- Adding a registry row from a target build session.
- Treating example-project framework conventions as domain defaults without a section 2 source.

## Maintainer mode: promotion into the skill

### Steps

1. Copy `profiles/_template/` to `profiles/<lang>/`.
2. Fill the 15 sections of `PROFILE.md` in contract order. Headings match [profile-contract.md](profile-contract.md) exactly.
3. Verify toolchain choices against official documentation sources at build time.
4. Record the verification in section 2 of the profile: source per choice, date, tool name.
5. Add templates under `templates/`. Every template file carries a `.tmpl` or `.example` suffix.
6. Write the template inventory table in `templates/README.md` format: template file, target path, placeholders.
7. Add seeds under `seeds/`. Every seed row carries file, expected rule, command, expected exit or finding signature.
8. Add false-positive probes: valid pattern, file, expected clean result.
9. Add one registry row in [../profiles/registry.md](../profiles/registry.md): id, dir, detection signals, status, docs-verify date.
10. Run the contract checklist at the end of [profile-contract.md](profile-contract.md).
11. Run seed verification against a sample clean tree for the language. Record command and result per seed in the change report.

## Template rules

- Suffix `.tmpl` or `.example` on every template file. The suffix keeps templates inert inside the skill repo.
- Copy rule: strip the suffix when installing into a target project.
- No live linter config at skill root. No active-name config inside a profile directory.
- Each placeholder binds to a section 13 domain slot or a section 3 value source.

## Seed rules

- Deliberate-violation fixtures carry the `.seed` marker in the file name or live under `seeds/`.
- Seed paths stay outside application lint scope in the target project by exclusion pattern.
- The skill repo lint scope excludes `seeds/` directories by path.
- A seed fixture never merges into example application code.

## Docs verification

- Consult official documentation for the formatter, stock linter, type gate, and custom rule host before selecting versions or settings.
- Log each consultation in profile section 2: choice, source, date.
- A choice with no logged source fails the contract checklist.

## Core stability rule

Core files do not change when adding a language:

- `SKILL.md`
- `references/core-workflow.md`
- `references/profile-contract.md`
- `references/rule-taxonomy.md`
- `references/classification.md`
- `references/exemptions-and-ratchets.md`
- `references/adding-a-language.md`
- `references/ai-workflow.md`

A language need that appears to require a core change is a contract defect.
Stop. Report the defect with the language, the section, and the missing mechanism.
The report goes to the skill owner. The profile stays unmerged until the contract gains a section or a class for the mechanism.

Build-time derivation needs no core change by construction: contract, taxonomy, and template already carry every mechanism a profile may use. A derivation that seems to need one stops around that class, reports the defect, and ships that class deferred — never as an invented core class.

Permitted core-adjacent change: one registry row in `profiles/registry.md` per language.
