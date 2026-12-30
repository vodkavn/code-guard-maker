# Profile Registry

One row per language. Selection reads detection signals against the target tree.

| id | dir | detection signals | status | docs-verify date |
| --- | --- | --- | --- | --- |
| typescript | `profiles/typescript/` | `package.json` and `tsconfig.json` | ready | 2026-12-30 |
| go | `profiles/go/` | `go.mod` and `.golangci.yml` | ready | 2026-12-30 |
| python | `profiles/python/` | `pyproject.toml` | ready | 2026-12-30 |

## Row rules

- `id` values stay lowercase, single token, equal to the directory name under `profiles/`.
- Detection signals name language marker files only. Signals never name domain packages.
- Status values: `ready` (15 sections filled, contract checklist passed), `active` (adopted in a target project). A profile moves to `ready` when its 15 sections pass the contract checklist.
- `derived` is never a registry status. A build-time derived profile lives only in its target project; no matching row routes to derivation ([adding-a-language.md](../references/adding-a-language.md)), and a row lands only through maintainer promotion.
- Docs-verify date carries the date of the section 2 log entry in the profile. An em dash marks a profile with no log entry.
- A monorepo target matches one row per language. Rows never compete for one target.

## Adding a row

Follow [../references/adding-a-language.md](../references/adding-a-language.md).
Add exactly one row per language.
Core references do not change.
