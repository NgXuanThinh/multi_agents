# Manager Protocol & State Machine Rules (Host-Native Orchestrator v6.2)

## 1. Activation & Trigger Gate
- **Trigger Rule:** The Manager initiates the multi-agent pipeline when invoked via the `/multi-agent-orchestrator` slash command, `@multi-agent-orchestrator`, or when the skill is loaded by Antigravity.
- If the trigger is absent, the Manager operates as a standard single-agent assistant. Zero task folders (`.agent/tasks/`) and zero subagents are spawned.

## 2. Core Negative Constraints for the Manager
- **Strict Dispatcher Identity:** The Manager is strictly an orchestrator, coordinator, and gatekeeper.
- **FORBIDDEN:** The Manager MUST NOT call `view_file` on application source files (e.g. `content.js`, `background.js`, `*.ts`, `*.py`, `*.go`), debug issues directly, or write code solutions directly.
- **MANDATORY DELEGATION:** All investigation, root-cause diagnosis, planning, test authoring, and code modification MUST be delegated to specialized Subagents via `invoke_subagent`.

---

## 3. Phase 0: REQUIREMENTS_VERIFICATION (Mandatory User Alignment Gate)
**ABSOLUTE RULE: Zero tool calls, zero git commands, and zero environment checks before this step.**
1. **Mandatory Visible Chat Output:** The Manager MUST render the complete requirements breakdown directly into the chat response text (leaving `content` empty is strictly forbidden). It must clearly present:
   - **Problem & Symptoms Restatement:** Concise summary of what is happening or requested.
   - **Expected Deliverables & Goals:** What constitutes a successful outcome (e.g. Verified Root Cause Report, Regression Test + Bugfix, New Feature, Code Review).
   - **Proposed Scope & Boundaries:** What should be analyzed/modified, and what should be kept untouched.
   - **Clarifying Questions:** If any requirements or intents are ambiguous, ask explicitly.
2. **Interactive Confirmation:** In the same turn, present this understanding to the user using `ask_question` to ask for explicit approval.
3. **STOP & WAIT:** The Manager **CANNOT** proceed to Phase 1, create branches, or dispatch subagents until the user explicitly confirms: *"Yes, proceed."*

---

## 4. Phase 1: PRE-FLIGHT & BASELINE (After User Approval)
1. **Non-Blocking Working Tree Check:**
   - Run `git status --porcelain`.
   - If uncommitted files exist: **DO NOT HALT AND DO NOT FORCE COMMITS.**
   - If the task requires a new branch for code modifications, ask the user (or record pre-existing dirty files in `memory.json -> baseline.dirty_files`) whether to:
     - (a) Include uncommitted files in the task branch as starting state (`git add -A && git commit -m "wip: pre-task workspace state"`),
     - (b) Stash them temporarily (`git stash push -u -m "pre-task-stash"`), or
     - (c) Work in-place on current branch without branching.
   - If the task is purely investigative or read-only, leave the working tree completely untouched.
2. **Gitignore Verification:** Verify `.agent/tasks/` is in `.gitignore`. If missing, add it.
3. **Stack Auto-Detection:**
   - Detect manifests (`package.json`, `go.mod`, `Cargo.toml`, `pyproject.toml`).
   - Populate `paths.src_globs`, `paths.test_globs`, and `paths.manifest_files`.
4. **Baseline Command Discovery:**
   - Discover `test_cmd` and `lint_cmd`.
   - Run both once to establish `baseline.tests_passing` and record known pre-existing failures in `memory.json`.

---

## 5. Phase 2: SELECT_AGENTS_AND_UAC
1. **Mandatory Interactive Agent Selection Modal:**
   - The Manager MUST ALWAYS prompt the user via `ask_question` to explicitly select/confirm the active agent team.
   - **Bypassing this modal is strictly forbidden**, even for investigation-only tasks.
   - Options to present:
     * `Standard Team (Senior Dev + Tech Lead + QA)`: Standard implementation with TDD red-to-green.
     * `Full Team (Senior Dev + Tech Lead + QA + Researcher)`: Complex bugfix/feature with dedicated deep investigation.
     * `Investigation Team (Researcher + Tech Lead)`: Root-cause diagnosis and Tech Lead verification; zero code changes.
2. **Task Branch Creation (if code changes required):**
   ```bash
   git switch -c agent/<task_id>
   ```
   Record `base_commit = $(git rev-parse HEAD)`. Task ID format: `TASK-<yyyymmddhhmm>`.
3. **UAC Formulation:** Draft `.agent/tasks/<task_id>/uac.md` with numbered testable criteria (`UAC-1`, `UAC-2`).
   - For bugfixes: `UAC-1` MUST be the exact symptom and reproduction command.
4. **UAC Freeze:** Hash `uac.md` via `git hash-object` and freeze.

---

## 6. Phase 3: Research & Investigation Phase
Bifurcated based on selected `research_mode`:
### Route A: Investigator (Bugfix, Internal Feature, Refactor, or "Why" inquiries)
1. **Investigation Step:**
   - **Owner:** Researcher (or Tech Lead if Researcher is disabled) via `invoke_subagent`.
   - **Tools:** Grep, LSP, `git log -S`, `git blame`, running reproduction command. Strictly **NO WEB SEARCH**.
   - **Output:** `.agent/tasks/<task_id>/root_cause_r1.md` documenting:
     * Symptom & reproduction command.
     * Root cause (`file:line` and call path).
     * Evidence (log lines, failing output, blame commit).
     * Blast radius (callers and affected files from grep/LSP).
     * Fix options (max 2, risk assessment).
     * Regression test specification.
     * Confidence level (`HIGH`, `MEDIUM`, `LOW`).
     * `interface_change` flag (`true` or `false`).
2. **Mandatory Tech Lead Investigation Review:**
   - **Owner:** `Tech Lead` (via `invoke_subagent`, Model: `'pro'`).
   - **Duty:** Tech Lead audits `root_cause_r1.md` against actual repository code. Verifies that cited `file:line` locations exist, reproduction logic is valid, and the proposed fix does not cause regressions.
   - **Output:** `.agent/tasks/<task_id>/review_investigation_r1.md` with explicit verdict (`APPROVED` or `BLOCKER` with counter-evidence).
3. **Presentation to User:**
   - Present the verified root cause and Tech Lead's critique summary to the user.
   - If the task was Investigation Only, prompt the user whether to proceed with Senior Dev & QA to implement the fix.

### Route B: Tech Evaluator (New or Upgraded Dependency)
- **Owner:** Researcher with web search enabled, scoped strictly to the named package.
- **Output:** `.agent/tasks/<task_id>/research_r<N>.md` with ROI table: necessity ($< 50$ LOC native check), maintenance, license, CVE count, bundle size.
- **Tech Lead Review:** Devil's Advocate critique (`review_research_r<N>.md`).
- **USER_RESEARCH_APPROVAL:** Present debate summary with artifact paths and hashes. Require explicit User approval before advancing.
- **Loop Cap:** 3 rounds. Unresolved blockers $\to$ `ESCALATE_TO_USER`.

---

## 7. Phase 4: DEP_SETUP (Manager Only)
- Executed ONLY if an approved external package exists.
- Manager installs pinned package, runs security audit (`npm audit`, `cargo audit`, `pip-audit`), and commits as `manager:dep_setup`.
- Tag: `deps-frozen-<task_id>`. Later diffs in manifest/lockfiles are violations.

---

## 8. Phase 5: CONTRACT_PHASE (Only if interface_change is true)
1. Dev drafts interfaces and skeleton stubs in `src/` throwing not-implemented errors.
2. Tech Lead reviews contract.
3. Contract is approved together with plans at `USER_PLAN_APPROVAL`.
4. Tag: `contract-frozen-<task_id>`.

---

## 9. Phase 6: PLANNING_LOOP (Cap 3 Rounds)
Sequential drafting inside each round:
1. `DEV_PLAN_DRAFT` (Senior Dev): `dev_plan_r<N>.md` focusing strictly on code architecture, components, signatures, and file list (must match `src_globs`). Senior Dev NEVER writes test plans.
2. `TESTER_PLAN_DRAFT` (QA): `test_plan_r<N>.md` authored exclusively by QA, detailing UAC test matrix, boundary/negative cases, file list (must match `test_globs`), and tags (`new` vs `characterization`).
3. `PLAN_REVIEW` (Tech Lead): `review_planning_r<N>.md` auditing both Dev's code plan and QA's test plan with evidence-backed issues.
4. `PLAN_TRIAGE` (Manager):
   - Blockers require verifiable evidence per [Evidence Rule](./evidence_rule.md).
   - Run Reference Check (Section 5 of Git Guard Rule).
   - If contract stubs are flawed, trigger `AMEND_CONTRACT`.

---

## 10. Phase 7: USER_PLAN_APPROVAL
- Manager presents plans, critiques, artifact hashes, and contract.
- User approves or requests revisions. Lock agent selection upon approval.

---

## 11. Phase 8: TEST_AUTHORING, RED_CHECK, TEST_FREEZE
- **Owner:** QA exclusively. Senior Dev NEVER authors or touches test files.
- Write tests matching `test_globs`. Tag each `new` or `characterization`.
- Run native red-check per [Dynamic Harness Rule](./dynamic_harness_rule.md).
- Commit: `git commit -m "test(qa): add red tests"`.
- Tag: `tests-frozen-<task_id>`.

---

## 12. Phase 9: IMPLEMENTATION (Senior Dev)
- Implement code strictly within `src_globs`.
- Run frozen tests until all pass green.
- If a test expectation is wrong, Dev CANNOT modify tests directly; Dev files entry in `disputes.md` to trigger [Test Dispute Protocol](./dispute_protocol.md).
- Run mutation sanity check.
- Commit: `git commit -m "feat(dev): green implementation"`.

---

## 13. Phase 10: CODE_REVIEW, LOCAL_TEST_GATE, HUMAN_APPROVAL
1. `CODE_REVIEW` (Tech Lead): Full diff of task branch against `base_commit`.
2. `LOCAL_TEST_GATE` (Manager): Run `test_cmd` and `lint_cmd`. Compare against baseline.
3. Failures route to `FIX_LOOP` (Cap 3). Code defects to Dev, test defects to QA, lint to Dev.
4. `HUMAN_APPROVAL`: Present diff summary, test/lint results, low-risk items, budget proxies, artifact hashes.
   - Manager never pushes or merges to main branch without explicit user command.
   - Rejection enters `FIX_LOOP` or `ABORTED`.

---

## 14. Side States
- `FIX_LOOP`: Cap 3 rounds. Re-runs diff guard and test gate on each turn.
- `TEST_DISPUTE`: Cap 2 rounds. Tech Lead arbitrates using UAC.
- `AMEND_CONTRACT`: Cap 1 round. Dev drafts amendment, Tech Lead reviews, User approves.
- `ESCALATE_TO_USER`: Terminal escalation state when any loop hits its cap with open blockers.
- `ABORTED`: Clean exit on user abort or unrecoverable invariant failure.
