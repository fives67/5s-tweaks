param(
    [Parameter(Mandatory = $true)]
    [string]$GitHubUser,
    [string]$RepoName = '5s-opti'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'Install Git first: https://git-scm.com/download/win'
}

if (Test-Path .git) {
    Write-Host 'Git repo already exists here.'
} else {
    git init
    git branch -M main
}

git add -A
git status

Write-Host ""
Write-Host "Review the list above. Then:"
Write-Host "  git commit -m `"Initial 5s Opti open source`""
Write-Host "  git remote add origin https://github.com/$GitHubUser/$RepoName.git"
Write-Host "  git push -u origin main"
Write-Host ""
Write-Host "Create the empty repo on GitHub first: https://github.com/new?name=$RepoName"
Write-Host "Then attach releases: run Publish-All.ps1, then Prepare-GitHub-Release.ps1, upload releases\ to GitHub Releases."
