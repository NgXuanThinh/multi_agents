# Git Branch & Per-Role Mechanical Boundary Guard Rule (v6.2)

## 1. Objective
Deterministically enforce file boundaries and prevent hallucinations across subagent roles using native Git CLI.

## 2. Per-Turn Guard & Commit Protocol
Prior to the first subagent turn, if uncommitted files were included, the Manager commits them as `base: pre-task workspace state` on `agent/<task_id>` and records `base_commit = $(git rev-parse HEAD)`.

### A. Read-Only Turns (Researcher, Tech Lead, Senior Dev during `INVESTIGATION`)
- Subagents in these states write strictly to `.agent/tasks/<task_id>/` artifacts.
- The Manager **does NOT execute git commit** (avoiding empty commits).
- The Manager verifies that tracked repository files remain untouched:
  ```bash
  git status --porcelain :(exclude).agent/tasks/
  ```
  If non-empty, a tracked file was improperly modified $\to$ immediate rollback via `git checkout -- .` and turn rejection.

### B. Modifying Turns (Senior Dev `IMPLEMENTATION`/`CONTRACT`, QA `TEST_AUTHORING`, or `FIX` turns)
- The Manager stages and commits:
  ```bash
  git add -A
  git commit -m "<role>:<state>:r<round>"
  git diff --name-only HEAD~1 HEAD
  ```
- Each commit strictly isolates one role's work relative to `HEAD~1`.

## 3. Role Path Matrix
| Role | Permitted Repository Modifications | Strictly Forbidden Paths |
| :--- | :--- | :--- |
| **Senior Dev** (`IMPLEMENTATION`, `FIX`) | Files matching `paths.src_globs` | `paths.test_globs`, `paths.fixtures_globs`, configs, manifests, CI |
| **Senior Dev** (`CONTRACT`) | `paths.contract_globs` and skeleton stubs | `paths.test_globs`, manifests, production logic |
| **Senior Dev** (`INVESTIGATION` when Researcher OFF) | Read-only on repo (writes `root_cause_r1.md` only) | Any tracked repository file |
| **QA** (`TEST_AUTHORING`, `FIX`) | Files matching `paths.test_globs` and `paths.fixtures_globs` | `paths.src_globs`, `paths.contract_globs`, manifests, configs |
| **Researcher / Tech Lead** | Read-only on repo | Any tracked repository file |
| **Manager** | Manifests and lockfiles in `DEP_SETUP` only | Application code in `src/` or `tests/` |

## 4. Subagent Artifact Allow-List (`.agent/tasks/<task_id>/`)
To prevent state tampering, subagents may only create/modify authorized artifacts:
- **Senior Dev:** `dev_plan_r<N>.md`, `root_cause_r1.md` (when Researcher OFF), `contract_r1.md`, `disputes.md`.
- **QA:** `test_plan_r<N>.md`, `generated_harness/**`, `reports/**`.
- **Tech Lead:** `review_planning_r<N>.md`, `review_investigation_r<N>.md`, `review_code_r<N>.md`, `review_research_r<N>.md`, `disputes.md`.
- **Researcher:** `root_cause_r1.md`, `research_r<N>.md`.
- **Manager-Only (Subagents Forbidden):** `memory.json`, `events.log`, `env_profile.md`, `uac.md`.

## 5. Mechanical Freeze Checks
After each turn, Manager executes diff checks against frozen git tags:
- `git diff --name-only deps-frozen-<task_id> HEAD`: Limited to manifest and lockfile paths, MUST be empty.
- `git diff --name-only contract-frozen-<task_id> HEAD`: Limited to `paths.contract_globs`, MUST be empty.
- `git diff --name-only tests-frozen-<task_id> HEAD`: Limited to `paths.test_globs`.
  * MUST be empty during Senior Dev `IMPLEMENTATION`.
  * **Exemption:** QA turns during `FIX_LOOP` (for test defects) or `TEST_DISPUTE` Verdict A may modify tests, followed by red-check verification and re-tagging `tests-frozen-<task_id>`.

## 6. Anti-Hallucination Reference Check
At `PLAN_TRIAGE` and `CODE_REVIEW`, the Manager categorizes plan file targets into two distinct groups:
1. **`Modify` (Existing Files):**
   ```bash
   git ls-files --error-unmatch <file_path>
   ```
   Must succeed (file must exist in git). Every cited symbol to be modified must exist via `git grep -n "<symbol_name>"`.
2. **`Create` (New Files):**
   ```bash
   git ls-files --error-unmatch <file_path>
   ```
   Must fail with non-zero exit code (ensures no collision or accidental overwrite of existing modules).
3. Any plan violating these existence/collision checks receives an **automatic BLOCKER** with the exact CLI error output.

## 7. Violation Rollback
1. Manager rejects the turn and logs the violation in `events.log`.
2. Manager resets the commit on the task branch:
   ```bash
   git reset --hard HEAD~1
   ```
3. Manager re-dispatches the subagent with the exact violating paths and rule violated. A second violation in the same loop consumes one round.
