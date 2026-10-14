# Git Branch & Per-Role Diff Guard Rule

## 1. Objective
Deterministically enforce role boundaries and isolation across subagents using native Git CLI. No foreign scripts required.

## 2. Task Branch Isolation
- All work executes strictly on `agent/<task_id>`.
- The user's original branch remains untouched until final approval and merge.

## 3. Per-Role Commit Protocol
After each subagent turn, the Manager stages all modified and untracked files and commits:
- After QA writes red tests:
  ```bash
  git add -A && git commit -m "test(qa): add red tests"
  git tag tests-frozen
  ```
- After Dev implements green code:
  ```bash
  git add -A && git commit -m "feat(dev): green implementation"
  ```

## 4. Glob Boundary Verification
Before advancing from `DEV_GREEN_EXECUTION` to `CODE_REVIEW`, Manager inspects:
```bash
# Verify QA only touched test globs
git diff --name-only contract-frozen..tests-frozen

# Verify Dev only touched src globs
git diff --name-only tests-frozen..HEAD
```

### Boundary Matrix:
| Role | Permitted Patterns | Strictly Forbidden Patterns |
| :--- | :--- | :--- |
| **QA** | Files matching `paths.test_globs` and `.agent/tasks/**` | Files matching `paths.src_globs`, root configs, CI |
| **Senior Dev** | Files matching `paths.src_globs` | Files matching `paths.test_globs`, root configs, CI |
| **Researcher / Tech Lead** | `.agent/tasks/**` only | Any repository code or test file |

## 5. Violation Rollback
If a role touches unauthorized files:
1. Manager rolls back the turn:
   ```bash
   git reset --hard HEAD~1
   ```
2. Manager reports the unauthorized files to the subagent and commands them to re-do the work strictly within their permitted globs.
