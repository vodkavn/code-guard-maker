# AI Workflow Sync

Proactive layer beside the reactive post-edit hook. The hook catches a
violation after an edit; the target project's own agent instructions teach
the standards before the first edit, so generated code passes the gates the
first time instead of failing at commit and looping through fix rounds.

## What syncs

A managed block generated from the single-source data file and the rule
inventory, installed into the instruction file(s) of every agent harness
selected at discover. The canonical home is `AGENTS.md` (read natively or
imported by most harnesses). Per-harness forms:

| Harness | Instruction file | Form |
| --- | --- | --- |
| OpenCode, Codex, generic agents | `AGENTS.md` | managed block in place (created when absent) |
| Claude Code | `CLAUDE.md` | managed block carrying the single import line `@AGENTS.md` when `AGENTS.md` is the canonical home; direct block when the target is Claude-only with an existing `CLAUDE.md` and no `AGENTS.md` |
| Cursor | `.cursor/rules/guard-lint.mdc` | whole file managed (`alwaysApply: true`), regenerated per sync |
| Muse | `.github/muse-instructions.md` | managed block: import/pointer to `AGENTS.md` plus the loop and ban essentials (entrypoint names and bans are contract-stable; stack specifics stay in `AGENTS.md`) |
| Antigravity, Gemini-style agents | `GEMINI.md` or the harness's AGENTS.md-equivalent | managed block in place |

Exact filenames and import syntax are re-verified against the installed
harness version at adoption time, under the same discipline as post-edit
hook registration (`harness-compatibility.md`). The canonical-home choice
is recorded in the target plan; `AGENTS.md` is the default.

## Managed block format

Markers, exact:

```
<!-- guard-lint:managed:start (regenerate from the data file; do not hand-edit) -->
...generated content...
<!-- guard-lint:managed:end -->
```

Merge rules:

- File absent: create it containing only the managed block.
- File present, no markers: append the block at the end; every existing byte
  stays untouched.
- File present, one marker pair: replace the bytes between the markers
  (inclusive) with the regenerated block; content outside is untouched.
- More than one marker pair, or a start marker without its end: halt and
  report; never guess which block is canonical.
- Hand edits inside the markers are overwritten at the next sync. The block
  header says so.

## Generated content

Fixed outline; stack lines come from the selected profile template
(`templates/ai/AGENTS.md.tmpl`), values from the data file keys named there:

1. Title line stating the guard system exists, with the data-file path and
   the rule-inventory path to read first.
2. Layout summary generated from the data file (layers and allowed edges, in
   the slot the profile template names). No threshold numbers in prose —
   name the data-file keys instead.
3. Edit loop: after each file change run the profile's `lint-edited-file`
   command (the post-edit hook runs it too; run it explicitly when no hook
   is registered) and fix findings from their fix hints.
4. Commit/push loop: run `check-fast` before committing and `check-full`
   before pushing; iterate until both exit 0. A red gate is a stop, not a
   suggestion.
5. Hard bans: no suppression/disable comments; no threshold pinned in
   config or prose (data file only); baselines shrink only through their
   update commands; escapes only as exemption-registry entries with reason,
   owner, and expiry; generated files are regenerated, never hand-edited;
   a missing tool or unavailable source fails loudly, never passes silent.
6. Changing the guards themselves: edit the data file and configs, re-run
   the sync (this block), then seed-verify per the core workflow. Domain
   values are owner-supplied slots — never copy values from examples.

## Regeneration triggers

Re-run the sync in the same change whenever any input changes: guard-data
or layout values (layers, patterns, budgets, flags), linter/rule configs,
entrypoint paths, the rule inventory, or the selected harness set. Re-running
with unchanged inputs produces an identical block (idempotent) — the verify
phase checks exactly that, plus marker presence in every selected harness
file and preservation of content outside the markers.

## Anti-patterns

- Hand-editing inside the markers (the next sync erases it silently).
- Overwriting a project's existing instruction files wholesale.
- Copying threshold numbers into the instructions (they drift from the data
  file; the hard gate bans threshold values in prose).
- Listing a partial/deferred rule as enforced in the instructions.
- Installing instructions for harnesses the target does not use.
- Treating the instructions as a substitute for the gates: the block points
  at the entrypoints; the entrypoints remain the verdict.

## Status in inventories

The rule inventory (§15 of the contract) gains its standing from the gates;
the AI-workflow sync is recorded per profile section 10 with the canonical
home, the harness files touched, and the last regeneration result. Sync
drift (a stale block) is a maker error caught at verify time, not a guard
finding at commit time.
