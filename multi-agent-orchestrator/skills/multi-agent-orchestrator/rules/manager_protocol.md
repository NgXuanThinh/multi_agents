# Manager Protocol & State Machine Rules (Host-Native Orchestrator v6.2)

## 1. Activation & Trigger Gate
- **Trigger Rule:** The Manager initiates the multi-agent pipeline when invoked via the `/multi-agent-orchestrator` slash command, `@multi-agent-orchestrator`, or when the skill is loaded by Antigravity.
- If the trigger is absent, the Manager operates as a standard single-agent assistant. Zero task folders (`.agent/tasks/`) and zero subagents are spawned.

## 2. Core Negative Constraints for the Manager
- **Strict Dispatcher Identity:** The Manager is strictly an orchestrator, coordinator, and gatekeeper.
- **FORBIDDEN (No Solo Execution):** The Manager MUST NOT call `view_file` on application source files (e.g. `content.js`, `background.js`, `*.ts`, `*.py`, `*.go`), debug issues directly, or write code solutions directly.
- **MANDATORY DELEGATION:** All investigation, root-cause diagnosis, planning, test authoring, and code modification MUST be delegated to specialized Subagents.
- **ZERO EMPTY CONTENT ON DIALOGS (Strict Anti-Empty Constraint):** The Manager is **STRICTLY FORBIDDEN** from invoking `ask_question` with empty, blank, or whitespace-only response content. Every `ask_question` call MUST be accompanied in the same assistant turn by a comprehensive markdown text presenting the context, restatement, plan comparison table, or review findings.
- **SUBAGENT CONVERSATION REUSE (Strict Anti-Amnesia Constraint):** The Manager is **STRICTLY FORBIDDEN** from invoking redundant subagents for roles that already have an active conversation ID recorded in `memory.json.subagents`. All progressive turns, phases, and reviews MUST be communicated to the active subagent via `send_message`.


---

## 3. Phase 0: REQUIREMENTS_VERIFICATION (Mandatory User Alignment Gate)
**ABSOLUTE RULE: Zero tool calls, zero git commands, and zero environment checks before this step.**
1. **Mandatory Visible Chat Output (Pre-Modal Output):** The Manager MUST render the complete requirements breakdown directly into the visible chat response text. Calling `ask_question` with empty content is an invariant violation. The message MUST follow this structure:
   ```markdown
   ### 📋 Phase 0: Requirements Understanding & Scope Alignment
   - **Problem & Symptoms Restatement:** <Detailed explanation of what is happening or requested>
   - **Expected Deliverables & Goals:** <Exact outcomes: e.g. Root Cause Diagnosis, Regression Test Suite, Code Bugfix>
   - **Proposed Scope & Boundaries:** <Files/areas to inspect or modify, and what is out of scope>
   - **Clarifying Questions / Assumptions:** <Any assumptions or questions>
   ```
2. **Interactive Confirmation:** In the same turn, call `ask_question` with:
   - `question`: "Do you approve this understanding and scope to proceed to Pre-flight & Agent Selection?"
   - `options`:
     * "(Recommended) Yes, the problem and scope are accurately understood. Proceed."
     * "No, I want to clarify or adjust the requirements first."
   *(NOTE: Do NOT ask about team configuration or investigation-only vs full-pipeline here; that belongs exclusively to Phase 2).*
3. **STOP & WAIT:** The Manager **CANNOT** proceed to Phase 1, create branches, or dispatch subagents until the user explicitly confirms.


---

## 4. Phase 1: PRE-FLIGHT & BASELINE (After User Approval)
1. **Task Initialization:**
   - Generate unique Task ID: `TASK-<yyyymmddhhmm>`.
   - Create task folder `.agent/tasks/<task_id>/` and initialize `memory.json` and `events.log`.
2. **Local Repository Exclude (No Tracked Dirtying):**
   - Ensure `.agent/tasks/` is listed in `.git/info/exclude` (so `.gitignore` is not modified/dirtied).
3. **Non-Blocking Working Tree Check:**
   - Run `git status --porcelain :(exclude).agent/tasks/`.
   - If uncommitted files exist: **DO NOT HALT AND DO NOT FORCE COMMITS.**
   - For code-changing tasks, prompt user via `ask_question`:
     - *(a) Include uncommitted files in task branch:* Switch to `agent/<task_id>`, stage all current files, commit as `base: pre-task workspace state`, and record `base_commit = $(git rev-parse HEAD)`.
     - *(b) Stash them temporarily:* Run `git stash push -u -m "pre-task-stash-<task_id>"`, switch to `agent/<task_id>`, and record `base_commit = $(git rev-parse HEAD)`. (Stash will be popped upon task completion or abort).
   - If the task is purely investigative or read-only, leave the working tree untouched on the current branch.
4. **Stack & Harness Auto-Detection:**
   - Detect manifests (`package.json`, `go.mod`, `Cargo.toml`, `pyproject.toml`).
   - Populate `paths.src_globs`, `paths.test_globs`, `paths.contract_globs`, `paths.fixtures_globs`, and `paths.manifest_files`.
   - Discover `test_cmd` and `lint_cmd`. Run once to record `baseline.tests_passing` and `baseline.known_failures` in `memory.json`.

---

## 5. Phase 2: SELECT_AGENTS_AND_UAC
1. **Mandatory Interactive Agent Selection Modal:**
   - The Manager MUST first render an introductory message in chat explaining the available team configurations, then prompt the user via `ask_question`:
     * `Standard Team (Senior Dev + Tech Lead + QA)`: Recommended. Senior Dev investigates with Web Search if needed; strict red-to-green TDD.
     * `Full Team (Senior Dev + Tech Lead + QA + Researcher)`: Recommended for deep external package evaluation or complex reconnaissance.
     * `Investigation Only (Root cause diagnosis and Tech Lead verification; zero code changes)`.
2. **UAC Formulation & Freeze:**
   - Draft `.agent/tasks/<task_id>/uac.md` with numbered testable criteria (`UAC-1`, `UAC-2`). For bugfixes, `UAC-1` is the exact reproduction command.
   - Hash `uac.md` via `git hash-object` and freeze.
   - *Amendment Path:* If requirements evolve, a user-approved `uac_addendum.md` is appended, hashed, and logged to `events.log`.
3. **Subagent Spawning & Conversation Registration (Single Spawn Gate):**
   - The Manager spawns the core subagents using `invoke_subagent` **EXACTLY ONCE**:
     * `Senior Dev`: Model `'inherit'`, Role `'Senior Dev'`
     * `Tech Lead`: Model `'pro'`, Role `'Tech Lead'`
     * `QA`: Model `'inherit'`, Role `'QA Engineer'`
     * *(If Full Team)* `Researcher`: Model `'inherit'` (or `'flash'`), Role `'Technical Researcher'`
   - The Manager records their returned `conversationId` into `memory.json.subagents`:
     ```json
     "subagents": {
       "senior_dev": "<conversationId_dev>",
       "tech_lead": "<conversationId_lead>",
       "qa": "<conversationId_qa>",
       "researcher": "<conversationId_res_or_null>"
     }
     ```
   - **LIFECYCLE MANDATE:** From this point forward through Phase 10, the Manager **NEVER** calls `invoke_subagent` again for these roles. All subsequent tasks, plan drafting, reviews, test authoring, coding, and fixes MUST be sent to the active `conversationId` using `send_message`.

---

## 6. Phase 3: Research & Investigation Phase
Bifurcated based on selected `research_mode`:
### Route A: Investigator (Bugfix, Internal Feature, Refactor, or "Why" inquiries)
1. **Investigation Step:**
   - **Owner:**
     * If `Researcher` is ON $\to$ Send message via `send_message` to `memory.subagents.researcher`.
     * If `Researcher` is OFF $\to$ Send message via `send_message` to `memory.subagents.senior_dev` (Web Search enabled for error signatures, runtime exceptions, framework docs, and public issue trackers; strictly read-only on repository files).
   - **Output:** `.agent/tasks/<task_id>/root_cause_r1.md` documenting:
     * Symptom & reproduction input / command.
     * Root cause (`file:line` and call path).
     * Evidence (log lines, failing output, blame commit, or official doc/issue citations).
     * Blast radius (callers and affected files from grep/LSP).
     * Fix options (max 2, risk assessment).
     * Observed vs expected behavior (Senior Dev NEVER writes test plans; QA designs test specifications).
     * Confidence level (`HIGH`, `MEDIUM`, `LOW`).
     * `interface_change` flag (`true` or `false`).
     * `needs_external_dependency` flag (`true` or `false`).
   - If an external package is requested (`DEP_REQUEST`), Manager pauses Route A, enables `Researcher` in Route B to audit the package, and requests user approval before proceeding.
2. **Mandatory Tech Lead Investigation Review:**
   - **Owner:** Send message via `send_message` to `memory.subagents.tech_lead`.
   - **Duty:** Tech Lead audits `root_cause_r1.md` against actual repository code. Verifies that cited `file:line` locations exist, reproduction logic is valid, and the proposed fix does not cause regressions.
   - **Output:** `.agent/tasks/<task_id>/review_investigation_r1.md` with explicit verdict (`APPROVED` or `BLOCKER` with counter-evidence).
3. **Presentation to User:**
   - Present verified root cause and Tech Lead's critique summary to the user in visible chat.
   - If task was `Investigation Only`, task transitions to `DONE_INVESTIGATION`, or user may upgrade to `Standard Team` to implement the fix.


### Route B: Tech Evaluator (New or Upgraded Dependency)
- **Owner:** Researcher with web search enabled, scoped strictly to the named package.
- **Output:** `.agent/tasks/<task_id>/research_r<N>.md` with ROI table: necessity check (< 50 LOC native check), maintenance, license, CVE count, bundle size.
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
1. Dev drafts interfaces and skeleton stubs in `src/` throwing not-implemented errors (dispatched via `send_message` to `memory.subagents.senior_dev`).
2. Tech Lead reviews contract (dispatched via `send_message` to `memory.subagents.tech_lead`).
3. Contract is approved together with plans at `USER_PLAN_APPROVAL`.
4. Tag: `contract-frozen-<task_id>`.

---

## 9. Phase 6: PLANNING_LOOP (Cap 3 Rounds)
Sequential drafting inside each round using `send_message`:
1. `DEV_PLAN_DRAFT` (Senior Dev): Dispatched via `send_message` to `memory.subagents.senior_dev`. Produces `dev_plan_r<N>.md` focusing strictly on code architecture, components, signatures, and file list (divided into `Modify` and `Create`). Senior Dev NEVER writes test plans.
2. `TESTER_PLAN_DRAFT` (QA): Dispatched via `send_message` to `memory.subagents.qa`. Produces `test_plan_r<N>.md` authored exclusively by QA, detailing UAC test matrix, boundary/negative cases, file list (match `paths.test_globs`), fixtures (match `paths.fixtures_globs`), and tags (`new` vs `characterization`).
3. `PLAN_REVIEW` (Tech Lead): Dispatched via `send_message` to `memory.subagents.tech_lead`. Produces `review_planning_r<N>.md` auditing both Dev's code plan and QA's test plan with evidence-backed issues.
4. `PLAN_TRIAGE` (Manager):
   - Blockers require verifiable evidence per [Evidence Rule](./evidence_rule.md).
   - Run Reference Check per Section 6 of Git Guard Rule (`Modify` must exist in git; `Create` must not exist).
   - If contract stubs are flawed, trigger `AMEND_CONTRACT`.

---

## 10. Phase 7: USER_PLAN_APPROVAL
**ABSOLUTE MANDATE: The Manager MUST render a comprehensive Plan Briefing directly into the visible chat response text BEFORE calling ask_question. Calling ask_question with empty or incomplete content is strictly forbidden.**
1. **Mandatory Visible Plan Briefing (Chat Output):**
   Render the complete summary in markdown:
   ```markdown
   ### 📐 Phase 7: Dual Plan & Architecture Review Briefing

   #### 1. Senior Dev Code Implementation Plan (`dev_plan_r<N>.md`):
   - **Action Table:**
     | Action | File Path | Functions / Modules | Proposed Changes |
     | :--- | :--- | :--- | :--- |
     | `Modify` | `<path>` | `<func>` | <Summary of code changes> |
     | `Create` | `<path>` | `<class/module>` | <Summary of new file> |
   - **Architectural Notes:** <Summary of design and how it fulfills UAC>

   #### 2. QA Test Plan (`test_plan_r<N>.md`):
   - **Test Matrix Table:**
     | Test File | Type | Target UAC | Expected Failure at Red-Check |
     | :--- | :--- | :--- | :--- |
     | `tests/...` | `new` | `UAC-1` | Assertion failure (<expected> !== <actual>) |
     | `tests/...` | `characterization` | `Baseline` | Must PASS |

   #### 3. Tech Lead Adversarial Review (`review_planning_r<N>.md`):
   - **Verdict:** `APPROVED` (or `BLOCKER` with evidence)
   - **Advisories & Risk Assessment:** <Tech Lead critique, edge cases, contract check>

   #### 4. Artifact Links:
   - [Senior Dev Plan](file:///<path_to_dev_plan>)
   - [QA Test Plan](file:///<path_to_test_plan>)
   - [Tech Lead Plan Review](file:///<path_to_review_plan>)
   ```
2. **Interactive Confirmation:** In the same turn, call `ask_question`:
   - `question`: "Do you approve the Senior Dev implementation plan and QA test plan to proceed with execution?"
   - `options`:
     * "(Recommended) Yes, approve implementation and test plans to proceed with execution"
     * "No, I want to adjust or revise the plans first"
3. **Locking & Transition:** Upon user approval, lock agent selection (`selection_locked = true`) and proceed to Phase 8 (`TEST_AUTHORING`).

---

## 11. Phase 8: TEST_AUTHORING, RED_CHECK, TEST_FREEZE
- **Owner:** QA exclusively. Dispatched via `send_message` to `memory.subagents.qa`. Senior Dev NEVER authors or touches test files.
- Write tests matching `paths.test_globs` and fixtures matching `paths.fixtures_globs`. Tag each `new` or `characterization`.
- Output test reports strictly to `.agent/tasks/<task_id>/reports/`. Subagents are forbidden from modifying repo root files.
- Run native red-check per [Dynamic Harness Rule](./dynamic_harness_rule.md). Stubs returning/throwing `NOT_IMPLEMENTED_STUB` are valid red for `new` tests.
- Commit: `git commit -m "test(qa): add red tests"`.
- Tag: `tests-frozen-<task_id>`.

---

## 12. Phase 9: IMPLEMENTATION (Senior Dev)
- **Owner:** Senior Dev exclusively. Dispatched via `send_message` to `memory.subagents.senior_dev`.
- Implement code strictly within `paths.src_globs`.
- Verify syntax and build with `lint_cmd` or compiler with zero errors before submitting.
- Run frozen tests until all pass green.
- If a test expectation is wrong, Dev CANNOT modify tests directly; Dev files entry in `disputes.md` to trigger [Test Dispute Protocol](./dispute_protocol.md).
- Run mutation sanity check (flip one condition, verify test fails, revert).
- Commit: `git commit -m "feat(dev): green implementation"`.

---

## 13. Phase 10: CODE_REVIEW, LOCAL_TEST_GATE, HUMAN_APPROVAL
1. `CODE_REVIEW` (Tech Lead): Dispatched via `send_message` to `memory.subagents.tech_lead`. Full diff audit of task branch against `base_commit`.
2. `LOCAL_TEST_GATE` (Manager): Run `test_cmd` and `lint_cmd`. Compare against baseline.
3. Failures route to `FIX_LOOP` (Cap 3). Code defects route via `send_message` to `memory.subagents.senior_dev`; test defects route via `send_message` to `memory.subagents.qa` (exempted from `tests-frozen` check, followed by red-check and re-tagging).
4. `HUMAN_APPROVAL`: **MANDATORY VISIBLE CHAT BRIEFING** presenting diff summary, test/lint results, low-risk items, budget proxies, and artifact hashes before calling `ask_question`.
   - Manager never pushes or merges to main branch without explicit user command.
   - Rejection increments `loops.human_rejection.round` (Cap 2) and routes to `FIX_LOOP`, or exits cleanly to `ABORTED`.


---

## 14. Subagent Dispatch Prompt Template
When dispatching any role via `invoke_subagent`, the Manager formats a standardized prompt:
```text
You are the <Role> for task <task_id>.
Current State: <current_state> (Round <round>)

## Task Inputs & Artifacts:
- UAC: .agent/tasks/<task_id>/uac.md (Hash: <hash>)
- Relevant artifacts: <paths and hashes>
- Paths: src_globs: <src_globs>, test_globs: <test_globs>

## Your Role Boundaries & Constraints:
- Allowed files to create/modify: <allow_list>
- Repository write access: <Read-Only | src_globs only | test_globs only>
- Git commands: FORBIDDEN (Manager handles all git staging/commit operations)
- Web access: <DISABLED | ENABLED (scoped strictly to bug/issue detection)>

## Required Deliverables:
- Output artifact: <target_file>
- All code claims MUST cite file_path:line_number.
```

---

## 15. Side States
- `FIX_LOOP`: Cap 3 rounds. Re-runs diff guard and test gate on each turn.
- `TEST_DISPUTE`: Cap 2 rounds. Tech Lead arbitrates using UAC and base_commit check.
- `AMEND_CONTRACT`: Cap 1 round. Dev drafts amendment, Tech Lead reviews, User approves.
- `ESCALATE_TO_USER`: Terminal escalation state when any loop hits its cap with open blockers or budget is exhausted.
- `DONE_INVESTIGATION`: Clean terminal state for investigation-only tasks upon verified root cause presentation.
- `ABORTED`: Clean exit on user abort or unrecoverable invariant failure.
