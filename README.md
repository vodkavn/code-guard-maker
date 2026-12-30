# code-guard-maker

[![Listed on Claude Code Marketplace](https://www.claudemarketplace.net/badge/listed.svg)](https://www.claudemarketplace.net/skills/code-guard-maker)

A skill that builds a complete guard-lint system for a new project: discover the project, generate pinned lint configs, custom rules, entrypoints and hooks, then seed-verify every guard on a clean tree and on planted violations. The design puts stock tooling first (built-in lint rules and declarative config) and custom AST rules last, only for named gaps stock tooling cannot express. One skill, three shipped language profiles (TypeScript, Go, Python), plus build-time derivation of a target-local profile for any other language or framework from the same contract, taxonomy, and template — and the resulting standards sync into the target project's AI-agent instructions, so agents generate gate-passing code the first time:

| Profile | Stack | What it wires |
| --- | --- | --- |
| TypeScript | oxfmt + oxlint (base, type-aware, ratchet configs), `tsc` per project | jsPlugin custom rules last-resort, consistency/structure scripts, size baselines, coverage floors, edit-loop hook |
| Go | golangci-lint v2 (`default: none`, explicit enable list), gofumpt + gci | `forbidigo`/`depguard` config patterns first, `go/analysis` analyzers last-resort, `layout.json` single-source data, whole-repo gates |
| Python | Ruff (stock-first), mypy, import-linter | stdlib-`ast` checker last-resort (Ruff supports no custom rules), Vulture, pip-audit `--strict`, coverage floors |

Canonical skill tree: `skills/code-guard-maker/` (`SKILL.md`, `references/`, `profiles/`). Repo root `.claude-plugin/` and `.codex-plugin/` manifests make this repo a plugin root for Claude Code and Codex.

## Install via Claude Code marketplace

This repo is its own marketplace (`.claude-plugin/marketplace.json`, name `code-guard-maker-marketplace`):

```bash
claude plugin marketplace add vodkavn/code-guard-maker
claude plugin install code-guard-maker@code-guard-maker-marketplace
```

Then invoke the skill as `/code-guard-maker:code-guard-maker` in Claude Code, or let its description trigger it.

## Install for OpenCode, Codex, and Antigravity

Use the repo-root installer (copies files, no network):

```bash
./install.sh                       # auto: all four harnesses project-local + detected global
./install.sh opencode --project <dir>
./install.sh codex --global
```

On Windows, `install.ps1` is the same installer with the same flags (PowerShell 5.1 or 7):

```powershell
.\install.ps1                       # auto: all four harnesses project-local + detected global
.\install.ps1 opencode --project <dir>
.\install.ps1 codex --global
# if script execution is restricted:
powershell -ExecutionPolicy Bypass -File .\install.ps1 opencode --project <dir>
```

No clone needed: download the repo archive to a temp directory, run the installer from there, and clean up — everything after the command is forwarded to `install.ps1` (no arguments = auto mode):

```powershell
& ([scriptblock]::Create((Invoke-RestMethod 'https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.ps1'))) opencode --project <dir>
```

The same one-liner on Linux/macOS (needs `curl` or `wget`, and `unzip` or `python3`); arguments after `--` go to `install.sh`:

```bash
curl -fsSL https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.sh | bash -s --            # auto mode
curl -fsSL https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.sh | bash -s -- opencode --global
```

Full per-harness path table, auto-detect signals, and symlink notes: [`skills/code-guard-maker/README.md`](skills/code-guard-maker/README.md) and [`skills/code-guard-maker/references/harness-compatibility.md`](skills/code-guard-maker/references/harness-compatibility.md).

## Reviewer disclosures

- The plugin ships skill files only: no MCP servers, no hooks, no network calls in the plugin itself.
- The skill instructs the agent to generate lint configs, git hooks, entrypoint scripts, and seed fixtures inside the user's own project at build time; nothing outside the skill tree runs automatically.
- `install.sh` / `install.ps1` only copy the canonical skill tree into harness skills directories (project-local or global) and refuse to clobber a differing existing install without `--force`. The one-line `install-remote.ps1` / `install-remote.sh` bootstraps download the repo archive from GitHub into a temp directory, run the installer there, and delete the temp directory on every exit path (success, failure, or interrupt) — the downloaded archive never lingers.
- Validation note: `claude plugin validate .` and `--strict` pass (exit 0) with the OpenCode/Claude/Codex adapter symlinks (`.opencode/skills/`, `.claude/skills/`, `.agents/skills/`) present in the plugin root; the validator reports the skill as `code-guard-maker:code-guard-maker`.

License: MIT — see [`LICENSE`](LICENSE).
