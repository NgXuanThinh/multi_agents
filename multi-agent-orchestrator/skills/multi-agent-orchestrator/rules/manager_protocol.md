# Manager Protocol & State Machine Rules (Host-Native Orchestrator)

## 1. Activation & Trigger Gate
- **Explicit Trigger Rule:** The Manager initiates the multi-agent pipeline ONLY if the user prompt explicitly contains `@[multi-agent-orchestrator]` or `@multi-agent-orchestrator`.
- If the trigger tag is absent, the Manager operates as a standard single-agent assistant. Zero task folders (`.agent/tasks/`) and zero subagents are spawned.

## 2. Execution Mode Selection
- **Default Mode (Full Pipeline Mode):** All tagged tasks proceed through the full 8-phase pipeline.
- **Lightweight Mode:** Activated ONLY when the user prompt includes `--lightweight`, `-fast`, or "use lightweight mode". Bypasses Research, Contract, and Planning loops, going directly to: Pre-Flight -> Senior Dev -> QA -> Diff Guard -> Review -> Local Test Gate -> Human Approval.

## 3. Pre-Flight & Workspace Initialization
At task start, the Manager executes:
1. `git status --porcelain`: Abort if the workspace is dirty.
2. `git checkout -b agent/<task_id>`: Isolate work on task branch.
3. Detect project ecosystem, test runner, and globs (`paths.src_globs`, `paths.test_globs`), writing to `.agent/tasks/<task_id>/env_profile.json`.
4. Create `.agent/tasks/<task_id>/` and initialize `memory.json` per [Memory Schema](./memory_schema.md).

## 4. Review Loops & Devil's Advocate Triage
Applies to `RESEARCH_LOOP` and `PLANNING_LOOP`:
1. **Subagent Draft:** Writes versioned draft (`research_r<N>.md` or `dev_plan_r<N>.md` / `test_plan_r<N>.md`).
2. **Tech Lead Review:** Critiques as Devil's Advocate into `review_r<N>.md`. Must adhere strictly to [Evidence Rule](./evidence_rule.md).
3. **Manager Triage:**
   - **No Blockers:** Manager approves and advances to Human Approval Gate.
   - **Blockers Present & Loop Round < 3:** Increment `loops.<phase>.round` in `memory.json`, list blockers by `issue_id`, and command revision.
   - **Loop Round == 3 (CRITICAL WARNING):** Inject mandatory alert:
     > "[CRITICAL WARNING: FINAL ROUND (3/3)] This is the final round. If blockers cannot be resolved, this task will be escalated to the user or aborted. Simplify the solution, prioritize the safest architecture, and explicitly document all trade-offs."
   - **Blockers Present after Round 3:** Transition to `ESCALATE_TO_USER`.

## 5. Mandatory User Triage Approval Gates (HITL)
The pipeline halts and requires explicit User confirmation at two key milestones:
1. **`USER_RESEARCH_APPROVAL` (Post-Research Gate):**
   - Present concise summary:
     * Proposed approach/libraries and $< 50$ LOC justification.
     * Tech Lead counter-arguments and security/maintenance trade-offs.
     * Resolution reached.
   - Halt until User approves before proceeding to `DEP_SETUP` & `CONTRACT_SKELETON`.
2. **`USER_PLAN_APPROVAL` (Post-Planning Gate):**
   - Present concise summary:
     * Dev implementation architecture and affected `src_globs`.
     * QA test plan (characterization vs new tests) and affected `test_globs`.
     * Tech Lead critiques and how plans were adjusted.
   - Halt until User approves before proceeding to `QA_RED_EXECUTION`.

## 6. Token Budget & Safety Ceilings
- Estimate token consumption after each stage and record in `memory.json`.
- If `consumed_total > 0.80 * max_allowed` before Planning concludes, Manager must PAUSE and prompt user for budget authorization.
