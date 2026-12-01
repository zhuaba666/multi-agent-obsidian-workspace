<#
.SYNOPSIS
    Dispatch a non-interactive task from Antigravity to the local Codex CLI.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$WorkDir,

    [string]$Task = "",
    [string]$TaskFile = "",

    [ValidateSet("read-only", "workspace-write", "review")]
    [string]$Mode = "read-only",

    [switch]$UseWorktree,
    [switch]$AllowNonGit,
    [string]$OutputFile = "",
    [string]$Model = "",
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

function Resolve-CodexBinary {
    $cmd = Get-Command codex -ErrorAction SilentlyContinue
    if ($cmd -and (Test-Path $cmd.Source)) {
        return $cmd.Source
    }
    $localAppData = $env:LOCALAPPDATA
    if (-not $localAppData) {
        $localAppData = Join-Path $env:USERPROFILE "AppData\Local"
    }
    $binRoot = Join-Path $localAppData "OpenAI\Codex\bin"
    if (Test-Path $binRoot) {
        $found = Get-ChildItem -Path $binRoot -Filter "codex.exe" -Recurse -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1
        if ($found) {
            return $found.FullName
        }
    }
    throw "codex.exe not found in PATH or '$binRoot'."
}

if (-not (Test-Path $WorkDir)) {
    throw "WorkDir does not exist: $WorkDir"
}
$resolvedWorkDir = (Resolve-Path $WorkDir).Path

$taskText = $Task
if ($TaskFile) {
    if (-not (Test-Path $TaskFile)) {
        throw "TaskFile does not exist: $TaskFile"
    }
    $taskText = Get-Content -Path $TaskFile -Raw -Encoding UTF8
}
if ([string]::IsNullOrWhiteSpace($taskText) -and $Mode -ne "review") {
    throw "Provide -Task or -TaskFile for mode '$Mode'."
}

$isGitRepo = Test-Path (Join-Path $resolvedWorkDir ".git")
if ($UseWorktree -and -not $isGitRepo) {
    throw "-UseWorktree requires a Git repository (.git missing in '$resolvedWorkDir')."
}
if (-not $isGitRepo -and -not $AllowNonGit) {
    throw "Target '$resolvedWorkDir' is not a Git repository. Confirm boundary and pass -AllowNonGit if intentional."
}

$codexExe = Resolve-CodexBinary

if (-not $OutputFile) {
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $OutputFile = Join-Path $env:TEMP "codex-collab-$stamp.md"
}
$outDir = Split-Path -Parent $OutputFile
if ($outDir -and -not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
}

$argsList = @("exec", "-C", $resolvedWorkDir, "-o", $OutputFile)

if ($Model) {
    $argsList += @("-m", $Model)
}

if ($UseWorktree) {
    $argsList += "--worktree"
} elseif (-not $isGitRepo) {
    $argsList += "--skip-git-repo-check"
}

switch ($Mode) {
    "read-only" {
        $argsList += @("-s", "read-only")
    }
    "workspace-write" {
        $argsList += @("-s", "workspace-write")
    }
    "review" {
        $argsList += "review"
        if ([string]::IsNullOrWhiteSpace($taskText)) {
            $argsList += "--uncommitted"
        } else {
            $argsList += "-"
        }
    }
}

if ($Mode -ne "review") {
    $argsList += "-"
}

Write-Output "CODEX_BIN=$codexExe"
Write-Output "WORK_DIR=$resolvedWorkDir"
Write-Output "OUTPUT_FILE=$OutputFile"
Write-Output "ARGS=$($argsList -join ' ')"

if ($DryRun) {
    Write-Output "DRY_RUN=true"
    exit 0
}

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$prevOutEnc = [Console]::OutputEncoding
$prevInEnc = [Console]::InputEncoding
$OutputEncoding = $utf8NoBom
[Console]::OutputEncoding = $utf8NoBom
[Console]::InputEncoding = $utf8NoBom

try {
    if ($Mode -eq "review" -and [string]::IsNullOrWhiteSpace($taskText)) {
        & $codexExe @argsList
    } else {
        $taskText | & $codexExe @argsList
    }
    $exitCode = $LASTEXITCODE
} finally {
    [Console]::OutputEncoding = $prevOutEnc
    [Console]::InputEncoding = $prevInEnc
}

Write-Output "EXIT_CODE=$exitCode"
if (Test-Path $OutputFile) {
    Write-Output "--- CODEX LAST MESSAGE ---"
    Get-Content -Path $OutputFile -Raw -Encoding UTF8
}
exit $exitCode
