# One-time: GitHub auth + create remote repo + push (GitHub CLI).
# Prerequisite: winget packages Git.Git and GitHub.cli (already installed if you followed the setup plan).
#
# Cursor editor (optional): press Ctrl+Shift+P, run "GitHub: Sign In", finish in the browser.
# Agent commits: in chat ask to stage/commit/push and approve terminal commands when prompted.
$ErrorActionPreference = "Stop"
$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
Set-Location $PSScriptRoot

gh auth status *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Opening GitHub device login. Approve in the browser, then run this script again if push did not happen."
    gh auth login -h github.com -p https -w
}

if (git remote get-url origin 2>$null) {
    git push -u origin main
    exit 0
}

$repoName = "cursor-test-config"
gh repo create $repoName --public --source . --remote origin --push
