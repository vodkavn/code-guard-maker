# Code Guard Maker

A skill that builds a complete guard-lint system for a new project.
It works in three steps: discover the project, generate configs and rules, verify with seeds.
Each language has its own profile. The skill core contains no language-specific content.

## Installation

The canonical skill directory is `skills/code-guard-maker/` in this repo.
Open this repo directly in each harness: the adapter directories at the repo root (`.opencode/skills/`, `.claude/skills/`, `.agents/skills/`) are symlinks to the canonical tree.
The repo root is also the plugin root for Claude Code (`.claude-plugin/plugin.json`) and Codex (`.codex-plugin/plugin.json`, pointing at `./skills/`).

Install into another project with the script at the repo root (copy, no symlink, safe on Windows).
Passing no harness selects auto mode: install all four harnesses at project level, plus the global level for harnesses detected on this machine.

```bash
./install.sh                                    # auto: all four harnesses + detected global ones
./install.sh opencode --project <project-dir>   # one harness, defaults to the current directory
./install.sh claude --project <project-dir>
./install.sh codex --project <project-dir>
./install.sh antigravity --project <project-dir>
./install.sh opencode --global                  # one harness globally (with a warning when not detected)
./install.sh claude --dry-run                   # print the plan only, write no files
./install.sh claude --force                     # replace a differing destination directory
```

On Windows, `install.ps1` (repo root, PowerShell 5.1 or 7) accepts the same arguments:

```powershell
.\install.ps1                                    # auto: all four harnesses + detected global ones
.\install.ps1 opencode --project <project-dir>
.\install.ps1 codex --global
powershell -ExecutionPolicy Bypass -File .\install.ps1 claude --dry-run   # when script execution is restricted
```

Without cloning the repo first: `install-remote.ps1` downloads the repo archive to a temp directory, runs `install.ps1` there with the forwarded arguments, then removes the temp directory:

```powershell
& ([scriptblock]::Create((Invoke-RestMethod 'https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.ps1'))) opencode --global
```

Same on Linux/macOS via `install-remote.sh` (arguments after `--` go to `install.sh`):

```bash
curl -fsSL https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.sh | bash -s -- opencode --global
```

Either script refuses to overwrite a destination directory that differs from the canonical copy when `--force` is missing, and prints the exact destination path. Symlinks in git can break on some Windows checkouts, so copy-based installation is the primary path.
Per-harness evidence details: see `references/harness-compatibility.md`. The version field lives only in the plugin manifests at the repo root; `SKILL.md` has no version field.

### Harness table

| Harness | Project path | Global path | Install command | Auto-detect signal (heuristic) | Docs status |
| --- | --- | --- | --- | --- | --- |
| OpenCode | `.opencode/skills/code-guard-maker/` | `~/.config/opencode/skills/code-guard-maker/` | `./install.sh opencode [--project <dir>\|--global]` | `opencode` on PATH, or `~/.config/opencode` exists | Verified (opencode.ai/docs/skills, 2026-12-30); symlink not verified |
| Claude Code | `.claude/skills/code-guard-maker/` | `~/.claude/skills/code-guard-maker/` | `./install.sh claude [--project <dir>\|--global]` | `claude` on PATH, or `~/.claude` exists | Verified (code.claude.com/docs/en/skills, 2026-12-30); symlink explicitly supported |
| Codex | `.agents/skills/code-guard-maker/` | `~/.agents/skills/code-guard-maker/` | `./install.sh codex [--project <dir>\|--global]` | `codex` on PATH, `~/.codex`, or `~/.agents/skills` exists | Verified (developers.openai.com/codex/skills, 2026-12-30); symlink explicitly supported |
| Antigravity | `.agents/skills/code-guard-maker/` | `~/.gemini/config/skills/code-guard-maker/` | `./install.sh antigravity [--project <dir>\|--global]` | `antigravity`/`agy` on PATH, or `~/.gemini` exists | Verified (antigravity.google/docs/skills, 2026-12-30); symlink mechanism unverified, use copy |

## Directory structure

The canonical skill tree lives at `skills/code-guard-maker/` in the repo. Paths below are relative to that directory.

| Path | Contents |
| --- | --- |
| `SKILL.md` | Skill entrypoint: when to use, when not to use, the three-speed model, halt gates |
| `README.md` | This document |
| `agents/openai.yaml` | Optional Codex metadata (display name, default prompt) |
| `references/harness-compatibility.md` | Per-harness skill path evidence, with URLs and access dates |
| `references/core-workflow.md` | Discover, generate, verify, deliverables list |
| `references/profile-contract.md` | Profile contract with 15 mandatory sections |
| `references/rule-taxonomy.md` | Guard classes and sample paths in `product`, `product-backend` |
| `references/classification.md` | Classification of shared, stack-specific, and domain content |
| `references/exemptions-and-ratchets.md` | Exemption registry and ratchet rules |
| `references/adding-a-language.md` | Steps for adding a new language |
| `profiles/registry.md` | Profile selection table by detection signals |
| `profiles/_template/PROFILE.md` | Profile skeleton with the 15 contract headings |
| `profiles/_template/templates/README.md` | Template file naming convention and inventory table format |
| `profiles/_template/seeds/README.md` | Seed table and false-positive probe formats |
| `profiles/typescript/` | TypeScript profile |
| `profiles/go/` | Go profile |
| `profiles/python/` | Python profile |

## Adding a language

1. Copy `profiles/_template/` to `profiles/<lang>/`.
2. Fill all 15 sections of `PROFILE.md` per `references/profile-contract.md`.
3. Add template files with a `.tmpl` or `.example` suffix under `templates/`.
4. Add seeds with expected results under `seeds/`.
5. Add one row to `profiles/registry.md`.
6. Verify the toolchain against official documentation and log it in section 2 of the profile.

The core (`SKILL.md` and `references/`) does not change when adding a language.
Details: see `references/adding-a-language.md`.

## Profile status

| Language | Directory | Status |
| --- | --- | --- |
| TypeScript | `profiles/typescript/` | Ready |
| Go | `profiles/go/` | Ready |
| Python | `profiles/python/` | Ready |

Each profile's status lives in the status column of `profiles/registry.md`.
