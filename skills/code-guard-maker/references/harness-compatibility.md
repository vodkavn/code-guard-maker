# Harness Compatibility

Per-harness skill discovery facts for this skill, from official documentation accessed 2026-12-30.
A path or mechanism without a source row in the tables below is `not verified`. Install instructions for a `not verified` mechanism are best-effort.

## Per-harness evidence

| Harness | Source URL | Accessed | Project-local skill path (verified) | Global/user skill path (verified) | Directory with `SKILL.md` suffices | Plugin/distribution manifest |
| --- | --- | --- | --- | --- | --- | --- |
| OpenCode | https://opencode.ai/docs/skills/ | 2026-12-30 | `.opencode/skills/<id>/SKILL.md`; compatibility: `.claude/skills/`, `.agents/skills/` | `~/.config/opencode/skills/<id>/SKILL.md`; compatibility: `~/.claude/skills/`, `~/.agents/skills/` | Yes. The skill ID comes from the path; frontmatter `name` is a display label. Recommended portable ID: lowercase kebab-case, 1-64 characters, aligned with the directory name | Not required for local discovery. Additional sources can be registered through the `skills` array in `opencode.json` |
| Claude Code | https://code.claude.com/docs/en/skills and https://code.claude.com/docs/en/plugins/create | 2026-12-30 | `.claude/skills/<skill-name>/SKILL.md` | `~/.claude/skills/<skill-name>/SKILL.md` | Yes. A symlinked skill folder is explicitly supported and loads once even when several locations point at the same target | Optional. A plugin is a directory with `.claude-plugin/plugin.json` (required `name`; optional `description`, `version`, `author`) plus a `skills/` directory of `<name>/SKILL.md` folders. This repo root carries that manifest, so the repo opens as plugin `code-guard-maker` |
| Codex (OpenAI) | https://developers.openai.com/codex/skills.md and https://developers.openai.com/plugins/build/plugins.md | 2026-12-30 | `$REPO_ROOT/.agents/skills/<skill-name>/SKILL.md` (also scanned from the working directory upward) | `$HOME/.agents/skills/<skill-name>/SKILL.md`; admin scope `/etc/codex/skills/` | Yes. `name` and `description` are required in frontmatter. Symlinked skill folders are explicitly supported and followed when scanning | Optional for local discovery. Distribution bundles skills in a plugin: a `.codex-plugin/plugin.json` compatibility manifest declaring `skills: "./skills/"` remains supported, and a portable root `plugin.json` with `name`, `version`, `description` also works. This repo root carries the compatibility manifest |
| Antigravity (Google) | https://antigravity.google/docs/skills/ and https://antigravity.google/docs/customization-discovery/ | 2026-12-30 | `<workspace-root>/.agents/skills/<skill-folder>/SKILL.md` (legacy `.agent/skills/` also recognized) | `~/.gemini/config/skills/<skill-folder>/SKILL.md`; cross-tool personal `~/.agents/skills/<skill-folder>/SKILL.md` | Yes, one level deep: each skill folder sits directly inside `skills/`. `description` is required; `name` defaults to the folder name | Plugin skills load from `~/.gemini/config/plugins/<plugin-folder>/skills/`. The plugin manifest shape for Antigravity was not obtained in this research (`not verified`); local discovery through `.agents/skills/` needs no manifest |

## Cross-tool Agent Skills standard

Source: https://agentskills.io/specification.md (accessed 2026-12-30).

- A skill is a directory containing at minimum `SKILL.md`, with optional `scripts/`, `references/`, and `assets/` directories.
- Frontmatter `name`: required, 1-64 characters, lowercase letters, numbers, and hyphens only, no leading/trailing/consecutive hyphens, and it must match the parent directory name.
- Frontmatter `description`: required, 1-1024 characters, non-empty, describing what the skill does and when to use it.
- Optional fields: `license`, `compatibility` (max 500 characters), `metadata`, `allowed-tools`.

Conformance in this skill:

- `name: code-guard-maker` is 16 characters, kebab-case, and equals the canonical directory name `skills/code-guard-maker/`.
- `description` length is measured by the batch verification script against the 1024-character ceiling (current value recorded in that script output).
- Codex documents skills as built on the open Agent Skills standard (https://developers.openai.com/codex/skills.md). Antigravity documents the same standard and its recommended bounds (`name` 64 characters, `description` 1,024 characters, body under 500 lines). OpenCode recommends the same portable ID shape. Claude Code truncates the combined `description` and `when_to_use` listing text at 1,536 characters. No frontmatter change was required by any verified constraint.

## Optional per-skill metadata

| File | Harness | Basis |
| --- | --- | --- |
| `agents/openai.yaml` | Codex | Optional UI metadata (display name, short description, default prompt) and invocation policy, per https://developers.openai.com/codex/skills.md. This skill ships a minimal file with no policy restriction, so implicit invocation stays enabled |
| `metadata.opencode/autoinvoke` | OpenCode | Optional frontmatter documented at https://opencode.ai/docs/skills/. Omitted here: the skill should stay discoverable by description in every harness |

## Symlink support by harness

| Harness | Symlinked skill folder | Basis |
| --- | --- | --- |
| Claude Code | Supported, explicitly | https://code.claude.com/docs/en/skills |
| Codex | Supported, explicitly | https://developers.openai.com/codex/skills.md |
| OpenCode | `not verified` in the fetched docs | Install with `install.sh` copy mode when a symlink does not resolve |
| Antigravity | `not verified` in the fetched docs | Install with `install.sh` copy mode when a symlink does not resolve |

Repo adapter symlinks (`.opencode/skills/code-guard-maker`, `.claude/skills/code-guard-maker`, `.agents/skills/code-guard-maker`) point at the canonical tree `skills/code-guard-maker/`. No adapter points back into an adapter directory, so no symlink loop exists. Git symlinks break on some Windows checkouts; `install.sh` / `install.ps1` copy instead of linking for that reason.

## Auto-detection signals in `install.sh` / `install.ps1`

Auto mode (no harness argument) installs the project-local layer for all four harnesses and the global layer only for detected harnesses. The signals below are heuristic choices made in the installers (`install.sh` on POSIX shells, `install.ps1` on Windows PowerShell 5.1/7, same flags and semantics); each probed path is a verified discovery path from the tables above. A signal presence is never claimed as documented detection behaviour.

| Harness | Signal 1 | Signal 2 | Signal 3 |
| --- | --- | --- | --- |
| OpenCode | `opencode` on PATH | Directory `~/.config/opencode` exists | — |
| Claude Code | `claude` on PATH | Directory `~/.claude` exists | — |
| Codex | `codex` on PATH | Directory `~/.codex` exists (holds `~/.codex/config.toml` per https://developers.openai.com/codex/skills.md) | Directory `~/.agents/skills` exists (verified user scope) |
| Antigravity | `antigravity` on PATH | `agy` on PATH (CLI name in Antigravity customization docs) | Directory `~/.gemini` exists (personal scope root) |

Explicit `<harness> --global` installs to the verified global path without requiring a signal and prints a warning line when no signal fired.

## Canonical layout decision

The canonical tree is `skills/code-guard-maker/` (SKILL.md plus `references/`, `profiles/`, templates, seeds) because both plugin systems place skills under a plugin-root `skills/` directory:

- Claude Code plugin layout: `<plugin>/skills/<name>/SKILL.md` with the manifest at `<plugin>/.claude-plugin/plugin.json` (this repo root is the plugin root).
- Codex plugin layout: plugin root `skills/` directory, declared by the compatibility manifest at `.codex-plugin/plugin.json` with `skills: "./skills/"`.

Root-as-skill was therefore replaced. Opening this repo in any harness discovers the skill through the adapter symlinks; installing into another project copies the canonical tree to that harness path (`install.sh`).
