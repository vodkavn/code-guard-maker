<#
.SYNOPSIS
Install the code-guard-maker skill into harness skills directories (Windows).

.DESCRIPTION
PowerShell counterpart of install.sh, with the same flags and semantics.
Installs copy the tree (never symlink), so Windows checkouts work.

Auto-detection signals (heuristic, chosen here; the paths they probe are the
Phase-A-verified discovery paths in references/harness-compatibility.md):
  opencode:    `opencode` on PATH, or directory ~/.config/opencode exists
  claude:      `claude` on PATH, or directory ~/.claude exists
  codex:       `codex` on PATH, or directory ~/.codex exists
               (static config dir, holds ~/.codex/config.toml per Codex docs),
               or directory ~/.agents/skills exists (verified user scope)
  antigravity: `antigravity` or `agy` on PATH, or directory ~/.gemini exists
               (personal scope root per Antigravity docs)
A global layer whose signals are all absent is skipped with a printed reason.
An explicit `<harness> --global` installs anyway and prints a warning line.

.EXAMPLE
  .\install.ps1
  Auto mode: project-local for all four harnesses, plus global for detected ones.

.EXAMPLE
  .\install.ps1 opencode --project .\my-project
  Explicit mode: that harness only, project-local by default.

.EXAMPLE
  .\install.ps1 codex --global
  Explicit global install (verified global path, detection not required).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\install.ps1 claude --dry-run
  Print the plan only, write no files, when script execution is restricted.

.NOTES
Canonical source tree: skills/code-guard-maker/ next to this script.
Options: --project <dir>  --force  --dry-run  -h|--help
Exit codes: 0 ok, 1 refused or canonical skill missing, 2 usage error.
#>
$ErrorActionPreference = 'Stop'

$prog = Split-Path -Leaf $PSCommandPath
$harness = ''
$scope = ''
$projectDir = '.'
$force = $false
$dryRun = $false

function Show-Usage {
    [Console]::Error.WriteLine("usage: $prog [opencode|claude|codex|antigravity] [--global|--project <dir>] [--force] [--dry-run]")
    [Console]::Error.WriteLine("       $prog            auto mode: all four harnesses, project-local plus detected global")
}

function Die-Parse([string]$Message) {
    [Console]::Error.WriteLine("$prog`: $Message")
    Show-Usage
    exit 2
}

$argsList = @($args)
$i = 0
while ($i -lt $argsList.Count) {
    $arg = [string]$argsList[$i]
    switch -Regex ($arg) {
        '^(opencode|claude|codex|antigravity)$' {
            if ($harness) { Die-Parse 'harness given twice' }
            $harness = $Matches[1]
        }
        '^--global$|^-Global$' {
            if ($scope) { Die-Parse '--global and --project are mutually exclusive' }
            $scope = 'global'
        }
        '^--project$|^-Project$' {
            if ($scope) { Die-Parse '--global and --project are mutually exclusive' }
            if ($i + 1 -ge $argsList.Count) { Die-Parse '--project needs a directory' }
            $scope = 'project'
            $projectDir = [string]$argsList[$i + 1]
            $i++
        }
        '^--force$|^-Force$' { $force = $true }
        '^--dry-run$|^-DryRun$' { $dryRun = $true }
        '^-h$|^--help$|^-Help$' { Show-Usage; exit 0 }
        default { Die-Parse "unknown argument: $arg" }
    }
    $i++
}

$repoRoot = Split-Path -Parent $PSCommandPath
$src = Join-Path $repoRoot 'skills/code-guard-maker'

if (-not (Test-Path -LiteralPath (Join-Path $src 'SKILL.md') -PathType Leaf)) {
    [Console]::Error.WriteLine("$prog`: canonical skill not found at $src")
    exit 1
}

function Get-FullPath([string]$Path) {
    if ([System.IO.Path]::IsPathRooted($Path)) {
        return [System.IO.Path]::GetFullPath($Path)
    }
    return [System.IO.Path]::GetFullPath((Join-Path $PWD.Path $Path))
}

function Get-ResolvedPath([string]$Path) {
    # Resolve a symlink (reparse point) to its target; plain paths just normalize.
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($null -ne $item -and $item.Target) {
        $target = [string]($item.Target | Select-Object -First 1)
        if ([System.IO.Path]::IsPathRooted($target)) {
            return [System.IO.Path]::GetFullPath($target)
        }
        return [System.IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $Path) $target))
    }
    return (Get-FullPath $Path)
}

$srcReal = Get-ResolvedPath $src
$projectDir = Get-FullPath $projectDir

function Get-Target([string]$HarnessName, [string]$ScopeName) {
    switch ("$HarnessName`:$ScopeName") {
        'opencode:global'     { Join-Path $HOME '.config/opencode/skills/code-guard-maker' }
        'opencode:project'    { Join-Path $projectDir '.opencode/skills/code-guard-maker' }
        'claude:global'       { Join-Path $HOME '.claude/skills/code-guard-maker' }
        'claude:project'      { Join-Path $projectDir '.claude/skills/code-guard-maker' }
        'codex:global'        { Join-Path $HOME '.agents/skills/code-guard-maker' }
        'codex:project'       { Join-Path $projectDir '.agents/skills/code-guard-maker' }
        'antigravity:global'  { Join-Path $HOME '.gemini/config/skills/code-guard-maker' }
        'antigravity:project' { Join-Path $projectDir '.agents/skills/code-guard-maker' }
    }
}

function Find-Signal([string]$HarnessName) {
    # Returns the found signal text, or $null when nothing fired.
    switch ($HarnessName) {
        'opencode' {
            if (Get-Command opencode -ErrorAction SilentlyContinue) { return 'opencode on PATH' }
            if (Test-Path -LiteralPath (Join-Path $HOME '.config/opencode') -PathType Container) { return 'dir ~/.config/opencode exists' }
        }
        'claude' {
            if (Get-Command claude -ErrorAction SilentlyContinue) { return 'claude on PATH' }
            if (Test-Path -LiteralPath (Join-Path $HOME '.claude') -PathType Container) { return 'dir ~/.claude exists' }
        }
        'codex' {
            if (Get-Command codex -ErrorAction SilentlyContinue) { return 'codex on PATH' }
            if (Test-Path -LiteralPath (Join-Path $HOME '.codex') -PathType Container) { return 'dir ~/.codex exists' }
            if (Test-Path -LiteralPath (Join-Path $HOME '.agents/skills') -PathType Container) { return 'dir ~/.agents/skills exists' }
        }
        'antigravity' {
            if (Get-Command antigravity -ErrorAction SilentlyContinue) { return 'antigravity on PATH' }
            if (Get-Command agy -ErrorAction SilentlyContinue) { return 'agy on PATH' }
            if (Test-Path -LiteralPath (Join-Path $HOME '.gemini') -PathType Container) { return 'dir ~/.gemini exists' }
        }
    }
    return $null
}

function Get-MissingSignalText([string]$HarnessName) {
    switch ($HarnessName) {
        'opencode'    { 'no opencode on PATH and no ~/.config/opencode dir' }
        'claude'      { 'no claude on PATH and no ~/.claude dir' }
        'codex'       { 'no codex on PATH, no ~/.codex dir, and no ~/.agents/skills dir' }
        'antigravity' { 'no antigravity/agy on PATH and no ~/.gemini dir' }
    }
}

function Test-SameAsSource([string]$Dst) {
    if (-not (Test-Path -LiteralPath $Dst)) { return $false }
    $dstReal = Get-ResolvedPath $Dst
    if ($dstReal -ieq $srcReal) { return $true }
    return $dstReal.StartsWith($srcReal + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)
}

function Test-Identical([string]$Dst) {
    # True when $Dst holds exactly the canonical files, byte for byte.
    if (-not (Test-Path -LiteralPath $Dst -PathType Container)) { return $false }
    $srcFiles = @(Get-ChildItem -LiteralPath $src -Recurse -File -Force)
    $dstFiles = @(Get-ChildItem -LiteralPath $Dst -Recurse -File -Force)
    if ($srcFiles.Count -ne $dstFiles.Count) { return $false }
    $dstByRelative = @{}
    foreach ($file in $dstFiles) {
        $dstByRelative[$file.FullName.Substring($Dst.Length)] = $file.FullName
    }
    foreach ($file in $srcFiles) {
        $relative = $file.FullName.Substring($src.Length)
        if (-not $dstByRelative.ContainsKey($relative)) { return $false }
        if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $dstByRelative[$relative]).Hash) { return $false }
    }
    return $true
}

$script:installed = 0
$script:already = 0
$script:sourceRepo = 0
$script:skipped = 0
$script:refused = 0

function Install-One([string]$HarnessName, [string]$ScopeName) {
    $dst = Get-Target $HarnessName $ScopeName
    $label = "$HarnessName/$ScopeName"
    $signal = ''

    if ($ScopeName -eq 'global') {
        $signal = Find-Signal $HarnessName
        if ($null -eq $signal) {
            $signal = ''
            if ($harness) {
                Write-Output "$label`: warning->not detected ($(Get-MissingSignalText $HarnessName)); installing to verified global path anyway -> $dst"
            } else {
                Write-Output "$label`: skipped->not detected: $(Get-MissingSignalText $HarnessName)"
                $script:skipped++
                return
            }
        }
    }

    if ((Test-Path -LiteralPath $dst) -and (Test-SameAsSource $dst)) {
        Write-Output "$label`: source-repo->adapters already in place -> $dst"
        $script:sourceRepo++
        return
    }

    if ($dryRun) {
        if ((Test-Path -LiteralPath $dst) -and (Test-Identical $dst)) {
            Write-Output "$label`: would-skip->already installed (identical) -> $dst"
            $script:already++
        } elseif ((Test-Path -LiteralPath $dst) -and -not $force) {
            Write-Output "$label`: would-refuse->existing target differs (use --force) -> $dst"
            $script:refused++
        } elseif (Test-Path -LiteralPath $dst) {
            Write-Output "$label`: would-install->replace existing (--force) -> $dst"
            $script:installed++
        } else {
            Write-Output "$label`: would-install-> $dst"
            $script:installed++
        }
        return
    }

    if (Test-Path -LiteralPath $dst) {
        if (Test-Identical $dst) {
            Write-Output "$label`: already->identical install present -> $dst"
            $script:already++
            return
        }
        if (-not $force) {
            [Console]::Error.WriteLine("$label`: refused->existing target differs from canonical tree (use --force) -> $dst")
            $script:refused++
            return
        }
        $dstItem = Get-Item -LiteralPath $dst -Force
        if ($dstItem.LinkType) {
            Remove-Item -LiteralPath $dst -Force
        } else {
            Remove-Item -LiteralPath $dst -Recurse -Force
        }
    }

    New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force | Out-Null
    Copy-Item -LiteralPath $src -Destination $dst -Recurse -Force
    if (($ScopeName -eq 'global') -and $signal) {
        Write-Output "$label`: installed->detected ($signal) -> $dst"
    } else {
        Write-Output "$label`: installed-> $dst"
    }
    $script:installed++
}

if ($harness) {
    # Explicit mode: one harness, one layer.
    if (-not $scope) { $scope = 'project' }
    Install-One $harness $scope
} else {
    # Auto mode: project-local for all four, global only when detected.
    if ($scope -eq 'global') {
        Die-Parse '--global needs an explicit harness (auto mode installs detected globals only)'
    }
    foreach ($h in @('opencode', 'claude', 'codex', 'antigravity')) {
        Install-One $h 'project'
    }
    foreach ($h in @('opencode', 'claude', 'codex', 'antigravity')) {
        Install-One $h 'global'
    }
}

Write-Output "summary: installed=$script:installed already=$script:already source-repo=$script:sourceRepo skipped=$script:skipped refused=$script:refused"
if ($dryRun) {
    Write-Output 'dry-run: no files written'
}
if ($script:refused -gt 0) { exit 1 }
