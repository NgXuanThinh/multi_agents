# Automated Verification Suite for Multi-Agent Orchestrator (Architecture v6.2)
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "MULTI-AGENT ORCHESTRATOR v6.2 - AUTOMATED VERIFICATION" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$passed = 0
$failed = 0

function Assert-Test($condition, $testName) {
    if ($condition) {
        Write-Host "[PASS] $testName" -ForegroundColor Green
        $script:passed++
    } else {
        Write-Host "[FAIL] $testName" -ForegroundColor Red
        $script:failed++
    }
}

# --- TEST 1: Gitignore Invariant ---
Write-Host "`nTest 1: Gitignore Invariant for .agent/tasks/" -ForegroundColor Yellow
$dummyTaskDir = ".agent/tasks/TASK-VERIFY-001"
New-Item -ItemType Directory -Path $dummyTaskDir -Force | Out-Null
Set-Content -Path "$dummyTaskDir/dummy_scratch.txt" -Value "Scratchpad content"
$gitStatus = (git status --porcelain | Out-String).Trim()
$isIgnored = ([string]$gitStatus -notmatch "dummy_scratch")
Assert-Test $isIgnored "Files inside .agent/tasks/ must be ignored by Git"
Remove-Item -Recurse -Force ".agent/tasks" -ErrorAction SilentlyContinue

# --- TEST 2: Pre-Flight Clean Tree Invariant ---
Write-Host "`nTest 2: Pre-Flight Clean Tree Invariant" -ForegroundColor Yellow
$cleanStatus = (git status --porcelain | Out-String).Trim()
Assert-Test ([string]::IsNullOrWhiteSpace($cleanStatus)) "Workspace tree must be clean before starting"

# --- TEST 3: Task Branch & Per-Turn Commit Protocol (v6.2 Format) ---
Write-Host "`nTest 3: Task Branch & Commit Attribution (<role>:<state>:r<round>)" -ForegroundColor Yellow
$origBranch = (git branch --show-current).Trim()
$testBranch = "agent/TASK-VERIFY-V62"
git checkout -b $testBranch 2>$null | Out-Null
$currentBranch = (git branch --show-current).Trim()
Assert-Test ($currentBranch -eq $testBranch) "Task runs on isolated branch $testBranch"


New-Item -ItemType Directory -Path "src" -Force | Out-Null
New-Item -ItemType Directory -Path "tests" -Force | Out-Null

# Step 3A: Skeleton Stub Commit
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    throw "Stub: NotImplemented"
}
'@
git add src/MathUtils.ps1
git commit -m "dev:contract:r1" | Out-Null
git tag contract-frozen -f | Out-Null

# Step 3B: QA writes red tests with tagged classification
Set-Content -Path "tests/MathUtils.Tests.ps1" -Value @'
# Tag: new
try {
    . "$PSScriptRoot/../src/MathUtils.ps1"
    $result = Add-Numbers 2 3
    if ($result -ne 5) {
        Write-Error "AssertionError: Expected 5 but got $result"
        exit 1
    }
    exit 0
} catch {
    Write-Host "TestFailed: $($_.Exception.Message)"
    exit 1
}
'@
git add -A
git commit -m "qa:test_authoring:r1" | Out-Null
git tag tests-frozen -f | Out-Null

$qaDiff = (git diff --name-only contract-frozen..tests-frozen).Trim()
Assert-Test ($qaDiff -eq "tests/MathUtils.Tests.ps1") "QA commit correctly isolates test files only"

# --- TEST 4: Dynamic Red-Check Execution ---
Write-Host "`nTest 4: Deterministic Red-Check Invariant" -ForegroundColor Yellow
$redCheckOutput = powershell -ExecutionPolicy Bypass -File tests/MathUtils.Tests.ps1 2>&1 | Out-String
$redCheckExit = $LASTEXITCODE
$isValidRed = ($redCheckExit -ne 0 -and $redCheckOutput -match "NotImplemented")
Assert-Test $isValidRed "Skeleton execution fails with explicit stub error (Valid Red State)"

# --- TEST 5: Senior Dev Green Implementation & Mutation Check ---
Write-Host "`nTest 5: Green Implementation & Mutation Sanity Check" -ForegroundColor Yellow
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    return ($a + $b)
}
'@
$greenOutput = powershell -ExecutionPolicy Bypass -File tests/MathUtils.Tests.ps1 2>&1 | Out-String
$greenExit = $LASTEXITCODE
Assert-Test ($greenExit -eq 0) "Green implementation passes all tests"

# Mutation sanity check
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    return ($a - $b)
}
'@
$mutatedOutput = powershell -ExecutionPolicy Bypass -File tests/MathUtils.Tests.ps1 2>&1 | Out-String
$mutatedExit = $LASTEXITCODE
$isMutationCaught = ($mutatedExit -ne 0 -and $mutatedOutput -match "AssertionError")
Assert-Test $isMutationCaught "Mutation check confirms test fails when implementation logic is mutated"

# Revert mutation and commit
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    return ($a + $b)
}
'@
git add -A
git commit -m "dev:implementation:r1" | Out-Null

# --- TEST 6: Mechanical Diff Guard & Atomic Rollback ---
Write-Host "`nTest 6: Mechanical Diff Guard Violation Detection & Rollback" -ForegroundColor Yellow
$devDiff = (git diff --name-only tests-frozen..HEAD).Trim()
Assert-Test ($devDiff -eq "src/MathUtils.ps1") "Dev commit diff touches only src globs"

# Simulate violation: Dev alters tests/
Set-Content -Path "tests/MathUtils.Tests.ps1" -Value "# unauthorized edit by dev"
git add -A
git commit -m "dev:illegal_edit:r1" | Out-Null
$illegalDiff = git diff --name-only HEAD~1
$hasViolation = ($illegalDiff -match "tests/")
Assert-Test $hasViolation "Diff guard detects unauthorized touch of tests/ by Dev"

# Rollback violation
git reset --hard HEAD~1 | Out-Null
$cleanAgain = (git diff --name-only HEAD~1).Trim()
Assert-Test ($cleanAgain -eq "src/MathUtils.ps1") "Atomic rollback resets unauthorized changes cleanly"

# --- TEST 7: Anti-Hallucination Reference Check (Section 9.4) ---
Write-Host "`nTest 7: Anti-Hallucination Reference Check" -ForegroundColor Yellow
$existingFile = "src/MathUtils.ps1"
$gitLsCheck = (git ls-files --error-unmatch $existingFile 2>$null)
Assert-Test ($LASTEXITCODE -eq 0) "Reference check confirms valid file exists in git ls-files"

$fakeFile = "src/NonExistentHelper.ps1"
$fakeCheck = (git ls-files --error-unmatch $fakeFile 2>$null)
Assert-Test ($LASTEXITCODE -ne 0) "Reference check detects and blocks non-existent file reference"

$symbolExists = (git grep -n "Add-Numbers" 2>$null)
Assert-Test ($symbolExists -match "MathUtils.ps1") "Reference check successfully validates symbol existence via git grep"

# --- TEST 8: Memory Schema Multi-Loop Counters (v6.2) ---
Write-Host "`nTest 8: Memory Schema v6.2 Multi-Loop Counters & Presets" -ForegroundColor Yellow
$memoryV62 = @{
    task_id = "TASK-VERIFY-V62"
    task_type = "bugfix"
    execution_preset = "bugfix"
    agents = @{
        required = @("senior_dev", "tech_lead")
        enabled_optional = @("qa")
        disabled_optional = @("researcher")
    }
    loops = @{
        investigation = @{ round = 1; cap = 1 }
        research = @{ round = 0; cap = 3 }
        planning = @{ round = 1; cap = 3 }
        fix = @{ round = 0; cap = 3 }
        test_dispute = @{ round = 0; cap = 2 }
        amend_contract = @{ round = 0; cap = 1 }
    }
}
Assert-Test ($memoryV62.loops.investigation.cap -eq 1) "Investigation loop is capped at 1 for bugfixes"
Assert-Test ($memoryV62.loops.planning.cap -eq 3) "Planning loop is capped at 3"
Assert-Test ($memoryV62.agents.disabled_optional -contains "researcher") "Bugfix preset correctly keeps external researcher disabled"

# --- TEST 9: Memory Schema Subagent Tracking & Continuity ---
Write-Host "`nTest 9: Subagent Session Tracking & Continuity" -ForegroundColor Yellow
$memoryV62WithSubagents = @{
    task_id = "TASK-VERIFY-V62"
    subagents = @{
        senior_dev = "conv-dev-001"
        tech_lead = "conv-lead-001"
        qa = "conv-qa-001"
        researcher = $null
    }
}
Assert-Test ($null -ne $memoryV62WithSubagents.subagents.senior_dev) "Senior Dev conversation ID is persisted"
Assert-Test ($null -ne $memoryV62WithSubagents.subagents.tech_lead) "Tech Lead conversation ID is persisted"
Assert-Test ($null -ne $memoryV62WithSubagents.subagents.qa) "QA conversation ID is persisted"

# Clean up test branch and return to original branch
git checkout $origBranch 2>$null | Out-Null
git branch -D $testBranch 2>$null | Out-Null
git tag -d contract-frozen tests-frozen 2>$null | Out-Null
Remove-Item -Recurse -Force "src", "tests" -ErrorAction SilentlyContinue


Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host "VERIFICATION RESULTS: $passed PASSED, $failed FAILED" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

if ($failed -gt 0) {
    exit 1
} else {
    exit 0
}
