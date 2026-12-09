<#
.SYNOPSIS
    Scaffold Git-Ape workflow files and deployment standards into a target repo.

.DESCRIPTION
    PowerShell parity for scaffold-repo.sh.

    - Creates target_repo_root/.github/workflows/ and .github/scripts/ if missing
    - Copies each template to its destination ONLY if destination does not exist
    - Prints "✓ Created" for new files, "⊝ Skipped" for collisions
    - Final line summarizes counts; lists skipped files at the end so the user
      can reconcile them manually
    - NEVER runs git add / commit / push / PR — the resulting files are left
      unstaged in the working copy

.PARAMETER TargetRepoRoot
    The target repository root to scaffold into.
    Default: `git rev-parse --show-toplevel`, or the current working directory
    if not inside a git repo.

.EXAMPLE
    pwsh .github/skills/git-ape-onboarding/scripts/scaffold-repo.ps1

.EXAMPLE
    pwsh .github/skills/git-ape-onboarding/scripts/scaffold-repo.ps1 C:\path\to\repo
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$TargetRepoRoot
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $PSCommandPath
$skillDir = Split-Path -Parent $scriptDir
$templatesDir = Join-Path $skillDir 'templates'

if (-not $TargetRepoRoot) {
    $TargetRepoRoot = (& git rev-parse --show-toplevel 2>$null)
    if ($LASTEXITCODE -ne 0 -or -not $TargetRepoRoot) {
        $TargetRepoRoot = (Get-Location).Path
    }
}

if (-not (Test-Path -LiteralPath $templatesDir -PathType Container)) {
    [Console]::Error.WriteLine("ERROR: templates directory not found at $templatesDir")
    exit 1
}

if (-not (Test-Path -LiteralPath $TargetRepoRoot -PathType Container)) {
    [Console]::Error.WriteLine("ERROR: target repo root not found: $TargetRepoRoot")
    exit 1
}

# src (relative to templates dir) : dst (relative to target_repo_root)
$mappings = @(
    @{ Src = 'workflows/git-ape-plan.yml';        Dst = '.github/workflows/git-ape-plan.yml' }
    @{ Src = 'workflows/git-ape-deploy.yml';      Dst = '.github/workflows/git-ape-deploy.yml' }
    @{ Src = 'workflows/git-ape-destroy.yml';     Dst = '.github/workflows/git-ape-destroy.yml' }
    @{ Src = 'workflows/git-ape-verify.yml';      Dst = '.github/workflows/git-ape-verify.yml' }
    @{ Src = 'workflows/git-ape-drift.md';        Dst = '.github/workflows/git-ape-drift.md' }
    @{ Src = 'workflows/git-ape-drift.lock.yml';  Dst = '.github/workflows/git-ape-drift.lock.yml' }
    @{ Src = 'scripts/adr-manager.sh';            Dst = '.github/scripts/adr-manager.sh' }
    @{ Src = 'copilot-instructions.md';           Dst = '.github/copilot-instructions.md' }
)

Write-Host "Scaffolding Git-Ape files into: $TargetRepoRoot" -ForegroundColor White
Write-Host ""

$created = 0
$skipped = 0
$skippedPaths = New-Object System.Collections.Generic.List[string]

foreach ($m in $mappings) {
    $srcPath = Join-Path $templatesDir $m.Src
    $dstPath = Join-Path $TargetRepoRoot $m.Dst

    if (-not (Test-Path -LiteralPath $srcPath -PathType Leaf)) {
        [Console]::Error.WriteLine("ERROR: template missing: $srcPath")
        exit 1
    }

    if (Test-Path -LiteralPath $dstPath) {
        Write-Host "  ⊝ Skipped  $($m.Dst) (already exists)" -ForegroundColor Yellow
        $skipped++
        $skippedPaths.Add($m.Dst) | Out-Null
    } else {
        $dstDir = Split-Path -Parent $dstPath
        if (-not (Test-Path -LiteralPath $dstDir)) {
            New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
        }
        Copy-Item -LiteralPath $srcPath -Destination $dstPath -Force
        Write-Host "  ✓ Created  $($m.Dst)" -ForegroundColor Green
        $created++
    }
}

Write-Host ""
Write-Host "Created $created file(s), skipped $skipped file(s)." -ForegroundColor White

if ($skipped -gt 0) {
    Write-Host ""
    Write-Host "Skipped files were left unchanged. Diff against the canonical templates with:"
    foreach ($path in $skippedPaths) {
        switch -Regex ($path) {
            '^\.github/copilot-instructions\.md$' {
                $srcRel = 'copilot-instructions.md'
            }
            '^\.github/scripts/adr-manager\.sh$' {
                $srcRel = 'scripts/adr-manager.sh'
            }
            '^\.github/workflows/' {
                $srcRel = "workflows/$([System.IO.Path]::GetFileName($path))"
            }
            default {
                $srcRel = $path
            }
        }
        Write-Host "  diff -u $path $templatesDir/$srcRel"
    }
}

Write-Host ""
Write-Host "Files were left UNSTAGED. Review them, then commit when ready."
