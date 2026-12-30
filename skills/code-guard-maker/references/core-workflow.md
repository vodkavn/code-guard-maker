# Core Workflow

Three phases: discover, generate, verify.
Phase order is fixed. Verify results gate the claim of done.

## 1. Discover

Answer every question. Record each answer in the target project plan.
A missing answer is a halt. Request the answer from the project owner.

### Stack

- Primary language and version.
- Runtime and package manager, with versions.
- Build tool and test runner, with versions.
- Monorepo or single repo. List every package target with its language.
- Surfaces per language target (language profile × surface is the selection grid):
  - TypeScript target: does it include a backend? a frontend? Shared surface is implicit and always present. Declared per target in guard-data (`surfaces.backend`, `surfaces.frontend`); stages for an absent surface print a `SKIP ... (no <surface> surface)` line and pass.
  - Go target: backend-only by profile scope. A frontend need routes to the TypeScript profile frontend surface, never to invented Go frontend rules.
  - Python target: backend-only by profile scope. A frontend need routes to the TypeScript profile frontend surface.
  - Monorepo note: surfaces are declared per target/package, with guard-data per target. One package's surface flags never leak into another package's stages.
- Source layout: `src/` layout, flat layout, or layer directories.

### Project shape

- Directory layer model: layers, allowed import direction between layers.
- Generated directories: generator name, output paths, regeneration command.
- Persistence owners: which packages own schema, migrations, and queries.
- Public API surfaces: packages other targets may import.

### Domain slots

The target project owner supplies each value. The maker copies no value from an example project.

- Audience / realm model: who may access which data, and the guard that enforces it.
- Error type and error writer API.
- Audit logging API.
- Clock and ID generation API.
- Money type and arithmetic rules.
- Naming vocabulary: approved domain terms for files, types, and schema objects.
- Sensitive-data marking: fields requiring masking or restricted logging.

### Enforcement surface

- CI provider: GitHub, GitLab, another provider, or none. Default: none.
- Agent harness: OpenCode, Claude Code, Codex, Antigravity, or a combination. Discovery paths per harness live in `harness-compatibility.md`.
- Git hook manager: native hooks directory or a hook tool.
- Branch protection owner: person or team receiving full-gate failures.

### Starting point

- Greenfield: empty target tree, guards built before application code.
- Brownfield: existing tree, guards built against live code.
- Brownfield entry mode: baseline existing violations in the exemption registry with owner and expiry, or fix-all before wiring gates. The owner chooses. The maker records the choice.

## 2. Generate

Generate in this order. Each step writes files into the target project.

1. Pin the toolchain. Record exact versions in the single-source data file.
2. Write formatter config and formatter check command.
3. Write stock linter config with default off and explicit enable list.
4. Write type-aware or typecheck gate config.
5. Write forbidden-pattern entries in config.
6. Write the single-source data file: layers, import rules, size thresholds, coverage floors, baselines, exemption registry path.
7. Write custom rules. Each rule ships with a fix hint and a test beside the rule.
8. Write whole-repo mechanisms: structure audit, naming check, generated-drift gate, dead-code gate, duplication gate.
9. Write size, complexity, and coverage ratchets. Baselines shrink only.
10. Write test-quality guards.
11. Write the exemption registry and the list-exemptions command.
12. Write entrypoints: `lint-edited-file`, `check-fast`, `check-full`.
13. Write git hooks: pre-commit calls `check-fast`, pre-push calls `check-full`.
14. Write the agent post-edit hook: reads stdin JSON, runs `lint-edited-file` on the edited file, exits 2 on findings, caps output lines.
15. Write CI config when the owner selects a provider. CI calls `check-full`. No provider writes no CI file.
16. Write the rule inventory doc: one row per rule, columns per the profile contract section 15.
17. Write seeds and false-positive probes per the profile contract section 12.

Templates come from the selected profile `templates/` directory.
Strip the `.tmpl` or `.example` suffix on copy into the target project.
Generated config lives in the target project only. The skill repo holds no live config.

## 3. Verify

Run every step. Record command and result per step.

1. Clean-tree pass. Run `check-fast` and `check-full` on the unmodified target tree. Both exit 0. A brownfield tree with registered exemptions passes with the registry loaded and reports each exemption by rule and path.
2. Per-seed fail. Introduce one seed at a time. Run the seed command. Exit code is non-zero or the finding signature matches the expected rule id. Remove the seed after the run.
3. False-positive probes. Run each probe file through its entrypoint. Exit code is 0. A probe proves a valid pattern stays clean.
4. Post-edit hook test. Edit a sample file with a planted violation. The hook exits 2 and prints the finding within the output cap. Revert the sample file. The hook exits 0 on the clean sample.
5. Entrypoint dry run. Run `lint-edited-file`, `check-fast`, and `check-full` by name. Each prints its scope. No entrypoint delegates to a missing tool.
6. Exemption checks. Run list-exemptions. Entries carry rule, path, reason, owner, expiry. An expired entry fails the gate. A stale entry with no matching finding fails the gate.
7. Ratchet checks. Attempt a baseline update with one added entry. The update command refuses. Attempt a coverage floor decrease. The update command refuses.
8. Missing-tool check. Run one gate with a required tool absent from PATH. The gate fails with a named missing tool. The gate never passes silently.

A failed step halts the run. Fix the guard or the tree. Re-run the full verify phase.

## 4. Deliverables

The target project receives:

- Pinned configs: formatter, stock linter, type-aware gate, forbidden patterns.
- Single-source data file: layers, import rules, thresholds, floors, baselines.
- Custom rules with fix hints and tests beside each rule.
- Entrypoints: `lint-edited-file`, `check-fast`, `check-full`.
- Git hooks: pre-commit, pre-push.
- Agent post-edit hook wiring for the selected harness.
- CI config calling `check-full`, when a provider is selected.
- Exemption registry with list and stale checks.
- Rule inventory doc: rule, enforced-by, entrypoint, status label.
- Seed fixtures and probe fixtures, excluded from application lint scope by path.
- Threshold values in the single-source data file only. Prose carries no threshold number.

A Partial status label in the inventory names the unenforced part of a rule.
A rule with only prose enforcement carries status prose-only. The inventory never lists a prose-only rule as enforced.
