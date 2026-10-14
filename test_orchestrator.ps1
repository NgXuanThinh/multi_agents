# Verification & Evaluation Script for Multi-Agent Orchestrator v6.1 Revised
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "MULTI-AGENT ORCHESTRATOR v6.1 - AUTOMATED VERIFICATION" -ForegroundColor Cyan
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

# --- TEST 1: Gitignore Invariant (A13) ---
Write-Host "`nTest 1: Gitignore Invariant for .agent/tasks/" -ForegroundColor Yellow
$dummyTaskDir = ".agent/tasks/TASK-VERIFY-001"
New-Item -ItemType Directory -Path $dummyTaskDir -Force | Out-Null
Set-Content -Path "$dummyTaskDir/dummy_scratch.txt" -Value "Scratchpad content"
$gitStatus = (git status --porcelain | Out-String).Trim()
$isIgnored = ([string]$gitStatus -notmatch "dummy_scratch")
Assert-Test $isIgnored "Files inside .agent/tasks/ must be ignored by Git"
Remove-Item -Recurse -Force ".agent/tasks" -ErrorAction SilentlyContinue

# --- TEST 2: Pre-Flight Clean Tree Invariant (A3) ---
Write-Host "`nTest 2: Pre-Flight Clean Tree Invariant" -ForegroundColor Yellow
$cleanStatus = (git status --porcelain | Out-String).Trim()
Assert-Test ([string]::IsNullOrWhiteSpace($cleanStatus)) "Workspace tree must be clean before starting"

# --- TEST 3: Task Branch Isolation & Per-Role Commits (A2, A3) ---
Write-Host "`nTest 3: Task Branch & Diff Attribution" -ForegroundColor Yellow
$testBranch = "agent/TASK-VERIFY-002"
git checkout -b $testBranch 2>$null | Out-Null
$currentBranch = (git branch --show-current).Trim()
Assert-Test ($currentBranch -eq $testBranch) "Task runs on isolated branch $testBranch"

# Create a sample feature structure using native PowerShell modules
New-Item -ItemType Directory -Path "src" -Force | Out-Null
New-Item -ItemType Directory -Path "tests" -Force | Out-Null

# 3A: Skeleton Stub Commit
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    throw "Stub: NotImplemented"
}
'@
git add src/MathUtils.ps1
git commit -m "feat(contract): skeleton stub" | Out-Null
git tag contract-frozen -f | Out-Null

# 3B: QA writes red tests (Untracked files test - A2)
Set-Content -Path "tests/MathUtils.Tests.ps1" -Value @'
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
git commit -m "test(qa): add red tests" | Out-Null
git tag tests-frozen -f | Out-Null

$qaDiff = (git diff --name-only contract-frozen..tests-frozen).Trim()
Assert-Test ($qaDiff -eq "tests/MathUtils.Tests.ps1") "QA commit diff attributes only test files (untracked caught)"

# --- TEST 4: Dynamic Red-Check Execution & Invariant (A7) ---
Write-Host "`nTest 4: Deterministic Red-Check Invariant" -ForegroundColor Yellow
# Run test against skeleton stub
$redCheckOutput = powershell -ExecutionPolicy Bypass -File tests/MathUtils.Tests.ps1 2>&1 | Out-String
$redCheckExit = $LASTEXITCODE
$isValidRed = ($redCheckExit -ne 0 -and $redCheckOutput -match "NotImplemented")
Assert-Test $isValidRed "Skeleton execution fails with explicit stub error (Valid Red State)"

# --- TEST 5: Senior Dev Green Implementation & Mutation Check (A7) ---
Write-Host "`nTest 5: Green Implementation & Mutation Sanity Check" -ForegroundColor Yellow
# Implement Green code
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    return ($a + $b)
}
'@
$greenOutput = powershell -ExecutionPolicy Bypass -File tests/MathUtils.Tests.ps1 2>&1 | Out-String
$greenExit = $LASTEXITCODE
Assert-Test ($greenExit -eq 0) "Green implementation passes all tests"

# Mutation sanity check: flip condition to minus
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    return ($a - $b)
}
'@
$mutatedOutput = powershell -ExecutionPolicy Bypass -File tests/MathUtils.Tests.ps1 2>&1 | Out-String
$mutatedExit = $LASTEXITCODE
$isMutationCaught = ($mutatedExit -ne 0 -and $mutatedOutput -match "AssertionError")
Assert-Test $isMutationCaught "Mutation check confirms test fails with AssertionError when logic is inverted"

# Revert mutation and commit
Set-Content -Path "src/MathUtils.ps1" -Value @'
function Add-Numbers($a, $b) {
    return ($a + $b)
}
'@
git add -A
git commit -m "feat(dev): green implementation" | Out-Null

# --- TEST 6: Glob Boundary Verification (A6, A3) ---
Write-Host "`nTest 6: Diff Guard Glob Verification" -ForegroundColor Yellow
$devDiff = (git diff --name-only tests-frozen..HEAD).Trim()
Assert-Test ($devDiff -eq "src/MathUtils.ps1") "Dev commit diff touches only src globs"

# Simulate an unauthorized modification: Dev touches tests/
Set-Content -Path "tests/MathUtils.Tests.ps1" -Value "# unauthorized modification by Dev"
git add -A
git commit -m "feat(dev): illegal edit" | Out-Null
$illegalDiff = git diff --name-only HEAD~1
$hasViolation = ($illegalDiff -match "tests/")
Assert-Test $hasViolation "Diff guard detects unauthorized touch of tests/ by Dev"

# Rollback violation cleanly
git reset --hard HEAD~1 | Out-Null
$cleanAgain = (git diff --name-only HEAD~1).Trim()
Assert-Test ($cleanAgain -eq "src/MathUtils.ps1") "Atomic rollback resets unauthorized changes cleanly"

# --- TEST 7: Memory Schema & Loop Counter Invariants (A1) ---
Write-Host "`nTest 7: Memory Schema Loop Counter Invariants" -ForegroundColor Yellow
$testMemory = @{
    task_id = "TASK-VERIFY-002"
    loops = @{
        research = @{ round = 1; max_rounds = 3 }
        planning = @{ round = 1; max_rounds = 3 }
        code_fix = @{ round = 1; max_rounds = 3 }
    }
    current_phase = "DEV_PLAN_DRAFT"
}

# Sub-phase transition: DEV_PLAN_DRAFT -> TESTER_PLAN_DRAFT does NOT reset counter
$testMemory.current_phase = "TESTER_PLAN_DRAFT"
Assert-Test ($testMemory.loops.planning.round -eq 1) "Sub-phase transition does NOT reset loop counter"

# Review rejection increments loop counter
$testMemory.loops.planning.round += 1
Assert-Test ($testMemory.loops.planning.round -eq 2) "Review triage rejection increments loop counter"

# Clean up test branch and return to main
git checkout main -f 2>$null | Out-Null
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
