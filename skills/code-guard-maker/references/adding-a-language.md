# Adding a Language

Add one profile. Change no core file.

## Steps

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

A language need that appears to require a core change is a contract defect.
Stop. Report the defect with the language, the section, and the missing mechanism.
The report goes to the skill owner. The profile stays unmerged until the contract gains a section or a class for the mechanism.

Permitted core-adjacent change: one registry row in `profiles/registry.md` per language.
