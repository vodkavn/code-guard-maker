<#
.SYNOPSIS
Install the code-guard-maker skill without cloning this repo first (Windows).

.DESCRIPTION
Downloads the repo archive from GitHub into a temporary directory, runs
install.ps1 from there with any forwarded arguments, then removes the
temporary directory on every exit path (success, failure, interrupt; the
finally block below). Nothing is left behind except the installed skill.

All arguments after the script name are forwarded to install.ps1, e.g.
`opencode`, `--global`, `--project <dir>`, `--force`, `--dry-run`.
With no arguments it runs install.ps1 in auto mode.

.EXAMPLE
  & ([scriptblock]::Create((Invoke-RestMethod 'https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.ps1')))

.EXAMPLE
  & ([scriptblock]::Create((Invoke-RestMethod 'https://raw.githubusercontent.com/vodkavn/code-guard-maker/master/install-remote.ps1'))) codex --global

.NOTES
Options: -ArchiveUrl <url-or-local-zip>  (default: the GitHub master archive)
Requires PowerShell 5.1 or 7. Exits non-zero when the installer does.
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$ArchiveUrl = 'https://github.com/vodkavn/code-guard-maker/archive/refs/heads/master.zip',
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$InstallArgs
)

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}

$workDir = Join-Path ([System.IO.Path]::GetTempPath()) ('code-guard-maker-' + [guid]::NewGuid().ToString('N'))
$exitCode = 0
try {
    New-Item -ItemType Directory -Path $workDir | Out-Null
    $zipPath = Join-Path $workDir 'code-guard-maker.zip'
    if (Test-Path -LiteralPath $ArchiveUrl -PathType Leaf) {
        Copy-Item -LiteralPath $ArchiveUrl -Destination $zipPath
    } else {
        Invoke-WebRequest -Uri $ArchiveUrl -OutFile $zipPath
    }

    $extractDir = Join-Path $workDir 'extract'
    Expand-Archive -LiteralPath $zipPath -DestinationPath $extractDir -Force

    $installer = Get-ChildItem -LiteralPath $extractDir -Recurse -Filter 'install.ps1' |
        Sort-Object { $_.FullName.Length } | Select-Object -First 1
    if (-not $installer) {
        throw "install.ps1 not found in downloaded archive: $ArchiveUrl"
    }

    $hostExe = (Get-Process -Id $PID).Path
    if (-not $hostExe) { $hostExe = 'powershell' }
    & $hostExe -NoProfile -File $installer.FullName @InstallArgs
    $exitCode = $LASTEXITCODE
} finally {
    Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue
}

if ($exitCode -ne 0) {
    throw "install.ps1 exited with code $exitCode"
}
