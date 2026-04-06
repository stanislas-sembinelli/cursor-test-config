# GitHub auth + create remote repo + push (GitHub CLI).
# Prerequisite: Git for Windows + GitHub CLI (winget: Git.Git, GitHub.cli).
#
# Non-interactive (so the agent can run this): either
#   - set environment variable GH_TOKEN or GITHUB_TOKEN to a PAT with repo scope, or
#   - create a one-line file named .gh-token in this folder (gitignored) with that PAT.
#
# Cursor: Ctrl+Shift+P -> "GitHub: Sign In" (optional, for editor features).
# Agent: ask to stage/commit/push and approve terminal commands when prompted.
$ErrorActionPreference = "Stop"
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
Set-Location $PSScriptRoot

function Ensure-GhAuth {
    $oldEap = $ErrorActionPreference
    $ErrorActionPreference = "SilentlyContinue"
    gh auth status 2>&1 | Out-Null
    $authed = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = $oldEap
    if ($authed) { return }

    $token = $env:GH_TOKEN
    if ([string]::IsNullOrWhiteSpace($token)) { $token = $env:GITHUB_TOKEN }
    if ([string]::IsNullOrWhiteSpace($token) -and (Test-Path ".gh-token")) {
        $token = (Get-Content ".gh-token" -Raw).Trim()
    }

    if (-not [string]::IsNullOrWhiteSpace($token)) {
        $token | gh auth login --hostname github.com --with-token
        if ($LASTEXITCODE -ne 0) { throw "gh auth login --with-token failed (exit $LASTEXITCODE)" }
        return
    }

    Write-Host "No GH_TOKEN / GITHUB_TOKEN / .gh-token found. Starting interactive browser login..."
    gh auth login -h github.com -p https -w
    if ($LASTEXITCODE -ne 0) { throw "gh auth login failed (exit $LASTEXITCODE)" }
}

Ensure-GhAuth

$oldEap = $ErrorActionPreference
$ErrorActionPreference = "SilentlyContinue"
$null = git remote get-url origin 2>&1
$hasOrigin = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = $oldEap
if ($hasOrigin) {
    git push -u origin main
    if ($LASTEXITCODE -ne 0) { throw "git push failed (exit $LASTEXITCODE)" }
    exit 0
}

$baseName = "cursor-test-config"
for ($attempt = 0; $attempt -lt 8; $attempt++) {
    $repoName = if ($attempt -eq 0) { $baseName } else { "${baseName}-$(Get-Random -Maximum 999999)" }
    if ($attempt -gt 0) {
        git remote remove origin 2>$null
    }
    Write-Host "Creating GitHub repo: $repoName"
    gh repo create $repoName --public --source . --remote origin --push
    if ($LASTEXITCODE -eq 0) { exit 0 }
    Write-Host "gh repo create failed with exit $LASTEXITCODE; retrying with another name if possible."
}

throw "Could not create and push repository after multiple attempts."
