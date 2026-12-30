---
name: code-guard-maker
description: Full-maker skill that builds a guard-lint system for a new project (discover, generate, seed-verify), extensible per language through profiles. Use when building guard lint for a new project or repo, setting up lint gates, or setting code standards. Triggers include "guard lint", "lint gate", "setup lint for a new project", "build a lint system", "build a guard system for Java/Rust/Ruby", "lint gate for a framework".
---

# Code Guard Maker

Build a complete guard-lint system for a new project.
Discover the project. Generate configs, custom rules, entrypoints and hooks.
Seed-verify every guard on a clean tree and on planted violations.
Select one language profile from [profiles/registry.md](profiles/registry.md).
Profiles carry language-specific content. Core files stay language-neutral.

## When to use

- A new project or repo needs a guard-lint system from zero.
- An existing project needs a guard system built to the profile contract.
- A language profile in [profiles/registry.md](profiles/registry.md) needs filling or extending.
- The target language or framework has no registry profile and needs a guard system derived at build time.
- An existing project's AI/agent instructions need the guard standards synced in, so agents generate gate-passing code the first time instead of failing at commit.

## When not to use

- Running lint on existing code without building or changing the guard system.
- Fixing a single lint finding in a project.
- Designing product behaviour, domain rules, or application logic.
- Adding business rules as lint rules without a domain owner in the target project.

## Three-speed enforcement model

Every profile wires the same rule set at three speeds.

| Speed | Entrypoint | Trigger | Scope |
| --- | --- | --- | --- |
| Edit loop | `lint-edited-file` | Agent or editor edit | Edited files only |
| Fast gate | `check-fast` | Pre-commit hook, before staging | Staged or changed scope |
| Full gate | `check-full` | Pre-push hook, CI | Whole repo |

The three entrypoints call the same rules with the same thresholds.
Speed changes scope and cost. Speed never changes the rule set.
CI calls the full entrypoint when the target project has CI.
A missing CI provider means the pre-push full gate is the top gate.
The skill asks the provider at discover time. Default value: none.
The hook runner (native hooks, pre-commit-compatible config, lefthook, husky+lint-staged) is a discover choice that never changes entrypoint names or verdicts. When GitHub is selected, generated workflows carry a workflow-guard job and full-SHA action pins.

## Workflow

Follow [references/core-workflow.md](references/core-workflow.md) in order.

1. Discover. Answer every discover question in section 1 of the core workflow.
2. Select a profile. Read [profiles/registry.md](profiles/registry.md). Match detection signals against the target project. No matching row: derive a target-local profile (see [Deriving a profile](#deriving-a-profile-for-an-uncovered-stack)) — never a stop for that reason alone.
3. Generate. Copy profile templates. Fill domain slots with values from the target project owner.
4. Wire. Install the three entrypoints, git hooks, and the agent post-edit hook.
5. Sync AI workflow. Install or refresh the managed guard block in the target's agent instruction files from the data file and rule inventory ([references/ai-workflow.md](references/ai-workflow.md)), preserving all content outside the markers.
6. Seed-verify. Run the verification steps in the core workflow. Record results against [profiles/_template/seeds/README.md](profiles/_template/seeds/README.md) format.

Reference map:

- [references/core-workflow.md](references/core-workflow.md) — discover, generate, verify, deliverables.
- [references/profile-contract.md](references/profile-contract.md) — the 15 mandatory profile sections.
- [references/rule-taxonomy.md](references/rule-taxonomy.md) — guard classes and instance paths.
- [references/classification.md](references/classification.md) — portable, stack-specific, domain-slot separation.
- [references/exemptions-and-ratchets.md](references/exemptions-and-ratchets.md) — exemption registry and ratchet rules.
- [references/adding-a-language.md](references/adding-a-language.md) — build-time derivation for uncovered stacks; maintainer promotion of a proven profile.
- [references/harness-compatibility.md](references/harness-compatibility.md) — per-harness skill discovery paths and install evidence.
- [references/ai-workflow.md](references/ai-workflow.md) — managed guard block for the target project's agent instruction files; merge rules and regeneration triggers.
- [profiles/registry.md](profiles/registry.md) — profile selection table.
- [profiles/_template/PROFILE.md](profiles/_template/PROFILE.md) — profile skeleton.

## Profile selection

Read the registry rows. Match the detection signals column against the target tree.
Select exactly one profile per language target.
Within a profile, select surfaces per target (TypeScript: shared always, backend/frontend by guard-data declaration; Go and Python: backend-only).
A monorepo with several languages selects one profile per language.
No matching row does not stop the build: derive a target-local profile per the next section. A derived profile declares its own surfaces in its section 1.

## Deriving a profile for an uncovered stack

No registry row is a derivation trigger, not a halt. Two cases; the full recipe lives in [references/adding-a-language.md](references/adding-a-language.md):

- **New framework on a covered language**: keep the language profile. Derive a framework addendum: detection stays the language markers, and framework layers, generated dirs, forbidden patterns, test-runner shapes, and ORM query-capture points attach to contract sections 6, 7, 11, and 13.
- **Uncovered language** (with or without a framework): derive a whole target-local profile from [profiles/_template/PROFILE.md](profiles/_template/PROFILE.md) against [references/profile-contract.md](references/profile-contract.md). The framework, when present, becomes the profile's primary surface specifics.

Derivation rules, all cases:

- Verify every toolchain choice against official documentation at build time; log source, date, and tool per choice in contract section 2. No logged source means no choice.
- Map every class in [references/rule-taxonomy.md](references/rule-taxonomy.md) to a mechanism for this stack, or label the class not-applicable or deferred with a reason. Portable mechanics (exemptions, three-speed wiring, seeds, inventory, secret scanning, hook/CI wiring) transfer unchanged.
- Climb the rungs in order: stock config and forbidden patterns first, rung-2 scripts next, rung-2.5 declarative pattern rules where syntax alone suffices, custom AST rules only through a host the ecosystem actually provides. No host means a rung-2 script is the ceiling; shapes needing types or scope beyond it are partial.
- Borrow shipped profiles as shape references only: analyzer host reads like the Go profile, lint-plugin host like the TypeScript profile, no custom-rule host like the Python profile. Mechanism shape may transfer; configs, version pins, and domain values never copy.
- The derived profile fills all contract sections inside the target project and carries status `derived`, never `ready`. Only maintainer promotion (adding-a-language maintainer mode) earns a registry row.
- Seed-verify a derived profile exactly as a shipped one (core workflow section 3). Anything unverified is partial or deferred in contract section 14 and in the inventory — never listed as enforced.
- Never edit the installed skill tree during a target build. A mechanism the contract or taxonomy cannot express is a contract defect: stop around that class, report it to the skill owner, and label the class deferred.

## Halt gates

Stop and report. Do not generate around a halt.

- A required entrypoint cannot run. Stop.
- A tool cannot install or a version cannot pin. Stop.
- The clean tree fails a guard. Stop. Fix the guard or the tree first.
- A seed violation passes without the expected finding. Stop. The guard is not enforced.
- A false-positive probe fails. Stop. Narrow the rule.
- A domain slot has no owner-supplied value. Stop. Request the value.
- Sources conflict on a toolchain choice. Stop. Request a decision.
- A derived toolchain choice has no official-docs source. Stop. Source it or drop the choice.

## Hard gates on output

- No silent skip. A missing tool, missing sibling repo, offline advisory source, or shallow clone produces a fail or an explicit blocked report. Never a pass.
- No suppression comment in generated code. The exemption registry is the sole escape, including for scanner-side allowlists (secret scanning, SAST skips, spelling dictionaries). See [references/exemptions-and-ratchets.md](references/exemptions-and-ratchets.md).
- No claim of done without clean-tree pass and seed verification. Every seed records file, expected rule, command, and exit or finding signature.
- No threshold value in prose. Every threshold lives in one single-source data file in the target project.
- No domain value copied from an example project. Domain slots take values from the target project owner only. See [references/classification.md](references/classification.md).

## Adding a language

Maintainer promotion lands a proven profile upstream: copy [profiles/_template](profiles/_template/PROFILE.md) to `profiles/<lang>/`, fill the 15 contract sections, add one registry row. Core files do not change.
A target build never does this itself: it derives a target-local profile instead (see [Deriving a profile](#deriving-a-profile-for-an-uncovered-stack)). Full detail: [references/adding-a-language.md](references/adding-a-language.md).
