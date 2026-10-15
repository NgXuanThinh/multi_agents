# Git Branch & Per-Role Mechanical Boundary Guard Rule (v6.2)

## 1. Objective
Deterministically enforce file boundaries and prevent hallucinations across subagent roles using native Git CLI.

## 2. Per-Turn Commit Protocol
Prior to the first subagent turn, if the workspace contained uncommitted files that the user chose to include in the task, the Manager commits them as `base: pre-task workspace state` on `agent/<task_id>`.

After every subsequent subagent turn, the Manager stages all modified and untracked files and commits:
```bash
git add -A
git commit -m "<role>:<state>:r<round>"
git diff --name-only HEAD~1 HEAD
```
Because `.agent/tasks/` is in `.gitignore`, task artifacts never pollute these diffs. Each commit isolates exactly one role's work relative to `HEAD~1`, providing exact attribution and preserving the user's initial code.

## 3. Role Path Matrix
| Role | Permitted Modifications | Strictly Forbidden Paths |
| :--- | :--- | :--- |
| **Senior Dev** (`IMPLEMENTATION`, `FIX`) | Files matching `paths.src_globs` | `paths.test_globs`, shared configs, manifests, CI |
| **Senior Dev** (`CONTRACT`, or `TEST_AUTHORING` when QA is off) | Contract paths and stubs; `test_globs` during test phase only | Everything else |
| **QA** (`TEST_AUTHORING`, `FIX`) | Files matching `paths.test_globs` | `paths.src_globs`, manifests, CI, contract paths |
| **Researcher / Tech Lead** | `.agent/tasks/**` only | Any tracked repository file |
| **Manager** | Manifests and lockfiles in `DEP_SETUP` only | Everything else |

## 4. Mechanical Freeze Checks
After each turn, Manager executes diff checks against frozen git tags:
- `git diff --name-only deps-frozen-<task_id> HEAD`: Limited to manifest and lockfile paths, MUST be empty.
- `git diff --name-only contract-frozen-<task_id> HEAD`: Limited to contract paths, MUST be empty.
- `git diff --name-only tests-frozen-<task_id> HEAD`: Limited to `test_globs`, MUST be empty.

Any non-empty diff is an immediate violation unless a formal `AMEND_CONTRACT` or `TEST_DISPUTE` is actively open.

## 5. Anti-Hallucination Reference Check
At `PLAN_TRIAGE` and `CODE_REVIEW`:
1. Every file path named in a plan or review must exist:
   ```bash
   git ls-files --error-unmatch <file_path>
   ```
   and must appear in `memory.json -> files_read`.
2. Every symbol named must be verifiable:
   ```bash
   git grep -n "<symbol_name>"
   ```
3. Any plan or review referencing a non-existent file or symbol receives an **automatic BLOCKER**.

## 6. Violation Rollback
1. Manager rejects the turn.
2. Manager resets the commit on the task branch:
   ```bash
   git reset --hard HEAD~1
   ```
3. Nothing outside the task branch is touched.
4. Manager re-dispatches the subagent with the exact violating paths and rule violated. A second violation by the same role in the same loop consumes one loop round.

## 7. Test Locking Enforcement
During `IMPLEMENTATION`, Manager can set test files to read-only:
- Windows PowerShell:
  ```powershell
  Get-ChildItem -Path $testGlobs | ForEach-Object { $_.IsReadOnly = $true }
  ```
  (Unlocked with `$false` when entering `FIX_LOOP` or `TEST_DISPUTE`).
