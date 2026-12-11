param(
    [Parameter(Mandatory = $true)]
    [string]$CommitMessage,

    [switch]$DryRun,
    [switch]$SkipChecks
)

$ErrorActionPreference = 'Continue'

function Fail-Sync {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
    exit 1
}

function Find-Git {
    $cmd = Get-Command git -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidates = @(
        "C:\Program Files\Git\cmd\git.exe",
        "C:\Program Files\Git\bin\git.exe",
        "C:\Program Files (x86)\Git\cmd\git.exe",
        "$env:LOCALAPPDATA\Programs\Git\cmd\git.exe"
    )
    foreach ($p in $candidates) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
Set-Location $RepoRoot

$Git = Find-Git
if (-not $Git) {
    Fail-Sync "Git executable not found on PATH or standard install directories."
}

if ([string]::IsNullOrWhiteSpace($CommitMessage) -or $CommitMessage.Trim().Length -lt 5) {
    Fail-Sync "A meaningful commit message (at least 5 characters) is required."
}

# 1. Verify git repository & branch state
& $Git rev-parse --is-inside-work-tree 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Fail-Sync "Not inside a Git repository: $RepoRoot"
}

$gitDir = (& $Git rev-parse --git-dir 2>&1).Trim()
if ((Test-Path (Join-Path $gitDir "MERGE_HEAD")) -or
    (Test-Path (Join-Path $gitDir "rebase-merge")) -or
    (Test-Path (Join-Path $gitDir "rebase-apply"))) {
    Fail-Sync "Repository has an unfinished merge or rebase. Resolve conflicts manually before syncing."
}

$branch = (& $Git symbolic-ref --short HEAD 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($branch)) {
    Fail-Sync "Detached HEAD detected. Switch to a branch (e.g. main) before pushing."
}
$branch = $branch.Trim()

$remoteUrl = (& $Git remote get-url origin 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($remoteUrl)) {
    Fail-Sync "No 'origin' remote is configured."
}
Write-Host "[INFO] Branch: $branch | Remote: $($remoteUrl.Trim())"

# 2. Check for pending changes
$statusLines = @(& $Git status --porcelain -uall)
if ($LASTEXITCODE -ne 0) {
    Fail-Sync "Failed to inspect git status."
}
$statusLines = @($statusLines | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
if ($statusLines.Count -eq 0) {
    Write-Host "[OK] Working tree clean. Nothing new to commit or push."
    exit 0
}

# 3. Validate sensitive file patterns & forbidden artifacts before staging
$blockedPathPatterns = @(
    '(^|/)\.env(\.|$)',
    '\.jks$',
    '\.keystore$',
    '\.pem$',
    '\.key$',
    '\.p12$',
    '\.pfx$',
    'google-services\.json$',
    'GoogleService-Info\.plist$',
    'service[-_]?account.*\.json$',
    'credentials?\.json$',
    '(^|/)id_rsa',
    '(^|/)id_ed25519',
    '\.apk$',
    '\.aab$',
    '\.ipa$',
    '\.zip$',
    '(^|/)screen_test_.*\.png$'
)

$changedFiles = @()
foreach ($line in $statusLines) {
    if ($line.Length -lt 4) { continue }
    $xy = $line.Substring(0, 2)
    if ($xy -match 'U' -or $xy -eq 'DD' -or $xy -eq 'AA') {
        Fail-Sync "Unmerged conflict path detected: $line"
    }
    $pathPart = $line.Substring(3).Trim().Trim('"')
    if ($pathPart -like '* -> *') {
        $pathPart = ($pathPart -split ' -> ')[-1].Trim().Trim('"')
    }
    $changedFiles += $pathPart

    foreach ($pat in $blockedPathPatterns) {
        if ($pathPart -imatch $pat -and $pathPart -notlike '*.env.example') {
            Fail-Sync "Blocked sensitive or artifact file detected in changes: '$pathPart' (matched '$pat'). Review or add to .gitignore before syncing."
        }
    }
}

# 4. Run repository sanity & code checks
if (-not $SkipChecks) {
    Write-Host "[CHECK] Running project integrity & syntax checks..."

    # 4a. Verify index.html & manifest.json are synced with android/ and web_ios_deploy/
    $rootIndex = Join-Path $RepoRoot "index.html"
    $androidIndex = Join-Path $RepoRoot "android\app\src\main\assets\index.html"
    $webIndex = Join-Path $RepoRoot "web_ios_deploy\index.html"
    if ((Test-Path $rootIndex) -and (Test-Path $androidIndex) -and (Test-Path $webIndex)) {
        $h1 = (Get-FileHash $rootIndex -Algorithm SHA256).Hash
        $h2 = (Get-FileHash $androidIndex -Algorithm SHA256).Hash
        $h3 = (Get-FileHash $webIndex -Algorithm SHA256).Hash
        if ($h1 -ne $h2 -or $h1 -ne $h3) {
            Fail-Sync "Asset mismatch: index.html, android/app/src/main/assets/index.html, and web_ios_deploy/index.html do not have identical SHA-256 hashes."
        }
    }

    $rootManifest = Join-Path $RepoRoot "manifest.json"
    $webManifest = Join-Path $RepoRoot "web_ios_deploy\manifest.json"
    if ((Test-Path $rootManifest) -and (Test-Path $webManifest)) {
        $m1 = (Get-FileHash $rootManifest -Algorithm SHA256).Hash
        $m2 = (Get-FileHash $webManifest -Algorithm SHA256).Hash
        if ($m1 -ne $m2) {
            Fail-Sync "Asset mismatch: manifest.json and web_ios_deploy/manifest.json differ."
        }
    }

    # 4b. JS syntax & DOM ID check on index.html (if node is available)
    $nodeCmd = Get-Command node -ErrorAction SilentlyContinue
    if ($nodeCmd -and (Test-Path $rootIndex)) {
        $nodeCheck = @'
const fs = require('fs');
const html = fs.readFileSync('index.html', 'utf8');
const match = html.match(/<script>([\s\S]*?)<\/script>/);
if (!match) { console.error('Missing <script> tag in index.html'); process.exit(1); }
new Function(match[1]);
const bodyHtml = html.split('<script>')[0];
const idsInHtml = new Set([...bodyHtml.matchAll(/id=["']([^"']+)["']/g)].map(m => m[1]));
const idsUsedInJs = [...new Set([...match[1].matchAll(/getElementById\(['"]([^'"]+)['"]\)/g)].map(m => m[1]))];
const missing = idsUsedInJs.filter(id => !idsInHtml.has(id));
if (missing.length > 0) {
  console.error('Missing DOM IDs referenced in JS:', missing.join(', '));
  process.exit(1);
}
console.log('Node JS & DOM check passed (' + idsUsedInJs.length + ' IDs verified).');
'@
        $nodeOutput = $nodeCheck | & $nodeCmd.Source 2>&1
        if ($LASTEXITCODE -ne 0) {
            Fail-Sync "index.html validation failed: $($nodeOutput -join '; ')"
        }
        Write-Host "[OK] $($nodeOutput -join ' ')"
    }

    # 4c. Check for leftover git conflict markers in modified text files
    foreach ($f in $changedFiles) {
        $full = Join-Path $RepoRoot $f
        if ((Test-Path $full -PathType Leaf) -and ($f -match '\.(html|js|json|xml|java|kt|kts|md|yml|yaml|ps1|css)$')) {
            $hit = Select-String -Path $full -Pattern '^(<<<<<<< |=======$|>>>>>>> )' -ErrorAction SilentlyContinue
            if ($hit) {
                Fail-Sync "Merge conflict markers found in $f (line $($hit[0].LineNumber))."
            }
        }
    }

    # 4d. Scan added diff lines AND untracked text files for high-confidence secret patterns
    $addedDiffLines = @(& $Git diff HEAD -- . 2>$null | Where-Object { $_ -match '^\+[^\+]' })
    $untrackedContent = @()
    $untrackedFiles = @(& $Git ls-files --others --exclude-standard)
    foreach ($uf in $untrackedFiles) {
        if ($uf -eq ".agents/skills/github-auto-sync/scripts/sync-github.ps1") { continue }
        $ufFull = Join-Path $RepoRoot $uf
        if ((Test-Path $ufFull -PathType Leaf) -and ($uf -match '\.(html|js|json|xml|java|kt|kts|md|yml|yaml|ps1|css|txt|properties)$')) {
            $untrackedContent += (Get-Content $ufFull -Raw -ErrorAction SilentlyContinue)
        }
    }
    $scanBlob = ($addedDiffLines -join "`n") + "`n" + ($untrackedContent -join "`n")
    $secretRegexes = @(
        'ghp_[A-Za-z0-9]{30,}',
        'github_pat_[A-Za-z0-9_]{30,}',
        'AIzaSy[0-9A-Za-z_-]{33}',
        'AKIA[0-9A-Z]{16}',
        '-----BEGIN (RSA |EC |OPENSSH |DSA |PGP )?PRIVATE KEY-----'
    )
    foreach ($rx in $secretRegexes) {
        if ($scanBlob -match $rx) {
            Fail-Sync "Potential hardcoded secret matched pattern '$rx' in uncommitted changes. Aborting push!"
        }
    }
}

# 5. Fetch remote state & refuse non-fast-forward overwrites
Write-Host "[SYNC] Checking remote repository (origin/$branch)..."
$fetchOut = & $Git fetch origin $branch 2>&1
if ($LASTEXITCODE -ne 0) {
    Fail-Sync "Failed to reach GitHub remote (origin/$branch): $($fetchOut -join ' ')"
}

& $Git show-ref --verify --quiet "refs/remotes/origin/$branch"
if ($LASTEXITCODE -eq 0) {
    $counts = (& $Git rev-list --left-right --count "HEAD...origin/$branch" 2>&1).Trim()
    if ($LASTEXITCODE -ne 0) {
        Fail-Sync "Unable to compare local branch against origin/$branch."
    }
    $parts = $counts -split '\s+'
    $ahead = [int]$parts[0]
    $behind = [int]$parts[1]
    if ($behind -gt 0) {
        Fail-Sync "Remote branch origin/$branch has $behind newer commit(s) not in your local workspace (ahead=$ahead, behind=$behind). Pull/rebase and resolve any conflicts first; never force-pushing."
    }
}

if ($DryRun) {
    Write-Host "[DRY-RUN] All checks passed. Files ready to commit ($($changedFiles.Count)):"
    $changedFiles | ForEach-Object { Write-Host "  - $_" }
    exit 0
}

# 6. Stage, commit, and push safely (no --force)
& $Git add -A
if ($LASTEXITCODE -ne 0) {
    Fail-Sync "git add failed."
}

$staged = @(& $Git diff --cached --name-only)
if ($staged.Count -eq 0) {
    Write-Host "[OK] No staged changes to commit."
    exit 0
}

$commitOut = & $Git commit -m $CommitMessage 2>&1
if ($LASTEXITCODE -ne 0) {
    Fail-Sync "git commit failed: $($commitOut -join ' ')"
}
$commitHash = (& $Git rev-parse --short HEAD).Trim()
Write-Host "[OK] Created commit $commitHash : $CommitMessage"

$pushOut = & $Git push origin $branch 2>&1
if ($LASTEXITCODE -ne 0) {
    Fail-Sync "git push failed (local commit $commitHash created, not pushed): $($pushOut -join ' ')"
}

Write-Host "[OK] Pushed commit $commitHash to origin/$branch successfully."
exit 0
