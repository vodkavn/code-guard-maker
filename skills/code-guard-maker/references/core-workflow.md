# Core Workflow

Three phases: discover, generate, verify.
Phase order is fixed. Verify results gate the claim of done.

## 1. Discover

Answer every question. Record each answer in the target project plan.
A missing answer is a halt. Request the answer from the project owner.

### Stack

- Primary language and version.
- Profile match: the registry id whose detection signals match this target, or uncovered — new language, new framework on a covered language, or new language plus framework. Uncovered stacks record the derivation inputs (framework name and version, marker files, any lint/format config already in the tree) and the derived-profile document path (default `docs/guard-profile-<id>.md`).
- Runtime and package manager, with versions.
- Build tool and test runner, with versions.
- Monorepo or single repo. List every package target with its language.
- Surfaces per language target (language profile × surface is the selection grid):
  - TypeScript target: does it include a backend? a frontend? Shared surface is implicit and always present. Declared per target in guard-data (`surfaces.backend`, `surfaces.frontend`); stages for an absent surface print a `SKIP ... (no <surface> surface)` line and pass.
  - Go target: backend-only by profile scope. A frontend need routes to the TypeScript profile frontend surface, never to invented Go frontend rules.
  - Python target: backend-only by profile scope. A frontend need routes to the TypeScript profile frontend surface.
  - Derived or framework-addendum target: surfaces are declared in the derived section 1 (a framework with its own conventions names them as its surface specifics); the language profile a framework rides on keeps its own surface declaration.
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
- Agent harness: OpenCode, Claude Code, Codex, Antigravity, or a combination. Discovery paths per harness live in `harness-compatibility.md`. Record the AI instruction files already in the tree (`AGENTS.md`, `CLAUDE.md`, `.cursor/rules/`, `.github/muse-instructions.md`, `GEMINI.md`) and the canonical-home choice for the guard block (default `AGENTS.md`); forms per harness live in `ai-workflow.md`.
- Git hook manager: native hooks directory or a hook tool. When the framework form is chosen for a new project, `prek` is the recommended runner (same config shape as pre-commit; entrypoints unchanged). Record the runner in the plan.
- Docs surface: does the target carry documentation trees worth a docs-lint stage (typos/markdownlint class)? Recorded as a data-file flag, never a profile-wide mandate.
- Publishing and monorepo flags (TypeScript targets): does the target publish packages (publint/arethetypeswrong stage) or span multiple packages with version-consistency needs (sherif/syncpack stage)? Recorded as data-file flags.
- Commit convention: Conventional Commits or free-form? A conventional choice installs the optional commit-msg lint hook; release automation stays with the owner.
- Test runner and environment routing: runner per target (Vitest/Jest/node:test, pytest, `go test` tiers), where DOM environments are declared (per-file pragma vs filename-suffix projects), and which tiers exist. The default environment is node; DOM is opt-in per file/project.
- Hot data paths: which routes/services are query-sensitive enough to carry statement budgets and scaling query-count tests, and which data-access call names the query-in-loop audit should list.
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
8. Write whole-repo mechanisms: structure audit, naming check, generated-drift gate, dead-code gate, duplication gate, secret scanning (staged plus committed-tree stages), and any flag-gated optional stages the discover answers selected.
9. Write size, complexity, and coverage ratchets. Baselines shrink only.
10. Write test-quality guards: test-smell rules for the chosen runner (assertion-less, duplicate/focused titles, tautologies, fixed sleeps), test-size ceilings by tier, the DOM-environment necessity/isolation audit where a DOM environment exists, and scaling statement-count tests with budgets for the hot paths recorded at discover.
11. Write the exemption registry and the list-exemptions command.
12. Write entrypoints: `lint-edited-file`, `check-fast`, `check-full`.
13. Write git hooks through the recorded runner: pre-commit calls `check-fast`, pre-push calls `check-full`. The runner choice (native, framework/`prek`, lefthook, husky+lint-staged) changes only how hooks invoke the entrypoints.
14. Write the agent post-edit hook: reads stdin JSON, runs `lint-edited-file` on the edited file, exits 2 on findings, caps output lines.
15. Sync the AI workflow: install or refresh the marker-delimited managed guard block in each selected harness's instruction file(s) from the data file and inventory ([ai-workflow.md](ai-workflow.md)); create `AGENTS.md` when absent, preserve all content outside the markers, never overwrite a project's instructions wholesale.
16. Write CI config when the owner selects a provider. CI calls `check-full`. No provider writes no CI file. When the provider is GitHub, the workflow also carries a workflow-guard job (actionlint + zizmor) over `.github/workflows`, every action reference pinned by full commit SHA, plus the Dependabot `github-actions` cooldown configuration that keeps pins current.
17. Write the rule inventory doc: one row per rule, columns per the profile contract section 15.
18. Write seeds and false-positive probes per the profile contract section 12.

Templates come from the selected profile `templates/` directory. A derived profile generates from its own section 3 inventory in the target project, with slot values from the same discover answers.
Strip the `.tmpl` or `.example` suffix on copy into the target project.
Generated config lives in the target project only. The skill repo holds no live config.

## Speed budgets and hook placement

Guard lint is heavy by nature. Placement is a design decision made at generate time, verified by measurement at verify time. A slow commit hook is a halt condition, not a note.

Classification (every generated stage):

- Scope ∈ {staged-files, changed-packages, full-repo}: staged-files reads only staged paths; changed-packages restricts to packages containing staged/changed files; full-repo walks the whole tree.
- Placement ∈ {edit-loop, commit hook, push hook/CI}: edit-loop runs on save/edit of one file; commit hook runs at commit time and must stay fast; push hook/CI runs the full repo with no speed budget comparable to commit.

Budgets are project slots in the single-source data file (`speedBudgets`: edit-loop, commit, and push totals plus optional per-stage keys). Starting-point suggestions only — the project measures its own repo and records its own numbers. The commit total is the tightest budget; push carries the whole-repo stages.

Verify duties (in the Verify phase below):

- Time every stage on the target tree (cold run). Record per-stage durations next to budget in the stage table (§10 of the profile contract).
- If the commit path exceeds its budget, fix placement or scope before claiming done: move the stage to push, narrow its scope to staged/changed, or apply a solution from the repertoire below. Re-time after the fix.

Solution repertoire when a script is too slow (apply in the same build, never defer silently):

- Staged scoping (the stage reads only staged paths, the lint-staged pattern).
- Changed-package restriction (lint only packages that contain changes).
- Batching per package or directory instead of spawning a process per file.
- Tool cache flags and pinned, prebuilt tool binaries (hash-named builds, no per-run installs).
- Stage parallelism with deterministic output ordering.
- Incremental diffing against HEAD (only new/grown violations block).
- Fail-fast in the commit path (first failure stops) versus full report in the push path.
- Per-stage timeouts with a named failure, never a hang.
- Network-dependent stages (advisory lookups) never enter the commit path; they are offline-unsafe by construction.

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
9. Speed check. Time the edit-loop, commit path (`check-fast`), and push path (`check-full`) on the clean target tree (cold run, stage-internal timers or `/usr/bin/time -p`). Record per-stage durations next to the `speedBudgets` values. Commit path over budget halts the run until placement or scope changes and the timing passes.
10. AI-workflow sync check. Re-run the sync from unchanged inputs: every selected harness file carries exactly one marker pair, regeneration produces zero diff, no template placeholder remains in an installed block, and content outside the markers matches the pre-sync file.

A failed step halts the run. Fix the guard or the tree. Re-run the full verify phase.

## 4. Deliverables

The target project receives:

- Pinned configs: formatter, stock linter, type-aware gate, forbidden patterns.
- Single-source data file: layers, import rules, thresholds, floors, baselines.
- Custom rules with fix hints and tests beside each rule.
- Entrypoints: `lint-edited-file`, `check-fast`, `check-full`.
- Git hooks: pre-commit, pre-push.
- Agent post-edit hook wiring for the selected harness.
- AI instruction files for the selected harnesses carrying the managed guard block (canonical home `AGENTS.md` unless discover recorded otherwise), regenerated from the data file and inventory.
- CI config calling `check-full`, when a provider is selected, plus the workflow-guard job and SHA-pinned actions when the provider is GitHub.
- Secret scanning config (staged and committed-tree stages wired into the entrypoints).
- Exemption registry with list and stale checks.
- Rule inventory doc: rule, enforced-by, entrypoint, status label.
- Derived profile document and taxonomy map (uncovered stacks only), with the inventory headed by the derived status.
- Seed fixtures and probe fixtures, excluded from application lint scope by path.
- Threshold values in the single-source data file only. Prose carries no threshold number.

A Partial status label in the inventory names the unenforced part of a rule.
A rule with only prose enforcement carries status prose-only. The inventory never lists a prose-only rule as enforced.
