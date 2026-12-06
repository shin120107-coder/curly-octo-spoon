
$ErrorActionPreference = "Stop"

$RepoRoot = $PSScriptRoot
$BuildDir = Join-Path $RepoRoot "build\web"
$DeployDir = Join-Path $RepoRoot ".gh-pages"
$Branch = "gh-pages"
$BaseHref = "/curly-octo-spoon/"

function Invoke-Git {
    param([string[]]$GitArgs)

    & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Git command failed."
    }
}

try {
    Set-Location $RepoRoot

    Write-Host "[1/5] Checking main branch..."

    $CurrentBranch = git branch --show-current
    if ($LASTEXITCODE -ne 0) {
        throw "Cannot detect current branch."
    }

    if ($CurrentBranch -ne "main") {
        throw "Please run this script on main branch."
    }

    $Status = git status --porcelain
    if ($LASTEXITCODE -ne 0) {
        throw "Cannot check git status."
    }

    if ($Status) {
        throw "Commit or stash your main branch changes first."
    }

    Write-Host "[2/5] Building Flutter Web..."

    & flutter build web --release --base-href $BaseHref
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter build failed."
    }

    if (!(Test-Path $BuildDir)) {
        throw "Build output not found."
    }

    Write-Host "[3/5] Preparing gh-pages..."

    Invoke-Git @("fetch", "origin")

    if (!(Test-Path $DeployDir)) {
        Invoke-Git @("worktree", "add", "-B", $Branch, $DeployDir, "origin/$Branch")
    }

    $Worktrees = git worktree list --porcelain
    if ($LASTEXITCODE -ne 0) {
        throw "Cannot list git worktrees."
    }

    $DeployPath = [System.IO.Path]::GetFullPath($DeployDir).TrimEnd('\')
    $WorktreeFound = $false

    foreach ($Line in $Worktrees) {
        if ($Line -like "worktree *") {
            $Path = $Line.Substring(9).TrimEnd('\')
            if ($Path -ieq $DeployPath) {
                $WorktreeFound = $true
            }
        }
    }

    if (!$WorktreeFound) {
        throw ".gh-pages is not a registered git worktree."
    }

    $DeployBranch = git -C $DeployDir branch --show-current
    if ($LASTEXITCODE -ne 0 -or $DeployBranch -ne $Branch) {
        throw ".gh-pages is not on gh-pages branch."
    }

    $DeployStatus = git -C $DeployDir status --porcelain
    if ($LASTEXITCODE -ne 0) {
        throw "Cannot check gh-pages status."
    }

    if ($DeployStatus) {
        throw "Commit or clean .gh-pages changes first."
    }

    Invoke-Git @("-C", $DeployDir, "merge", "--ff-only", "origin/$Branch")

    Write-Host "[4/5] Copying build files..."

    Get-ChildItem -LiteralPath $DeployDir -Force |
        Remove-Item -Recurse -Force

    Copy-Item -Path (Join-Path $BuildDir "*") `
        -Destination $DeployDir -Recurse -Force

    Write-Host "[5/5] Committing and pushing..."

    Invoke-Git @("-C", $DeployDir, "add", "-A")

    $Changes = git -C $DeployDir status --porcelain
    if ($LASTEXITCODE -ne 0) {
        throw "Cannot check deployment changes."
    }

    if ($Changes) {
        Invoke-Git @("-C", $DeployDir, "commit", "-m", "Deploy Flutter web build")
        Invoke-Git @("-C", $DeployDir, "push", "origin", $Branch)
    }
    else {
        Write-Host "No changes to deploy."
    }

    Write-Host ""
    Write-Host "Deployment completed successfully!" -ForegroundColor Green
    Write-Host "https://shin120107-coder.github.io/curly-octo-spoon/"
}
catch {
    Write-Host ""
    Write-Host "ERROR: $_" -ForegroundColor Red
    exit 1
}
