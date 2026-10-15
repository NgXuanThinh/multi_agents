# Manager Protocol & State Machine Rules (Host-Native Orchestrator v6.2)

## 1. Activation & Trigger Gate
- **Explicit Trigger Rule:** The Manager initiates the multi-agent pipeline ONLY if the user prompt explicitly contains `@[multi-agent-orchestrator]` or `@multi-agent-orchestrator`.
- If the trigger tag is absent, the Manager operates as a standard single-agent assistant. Zero task folders (`.agent/tasks/`) and zero subagents are spawned.

## 2. Phase 0: INIT & Pre-Flight (Manager Only)
1. **Trigger Check:** Confirm `@[multi-agent-orchestrator]`. If absent, handle as normal single-agent prompt.
2. **Clean Tree Verification:** Run `git status --porcelain`. If output is non-empty, halt immediately and ask user to commit or stash. Do not continue.
3. **Gitignore Verification:** Verify `.agent/tasks/` is in `.gitignore`. If missing, add it and commit.
4. **Task Branch Creation:**
   ```bash
   git switch -c agent/<task_id>
   ```
   Record `base_commit = $(git rev-parse HEAD)`. Task ID format: `TASK-<yyyymmddhhmm>`.
5. **Stack Auto-Detection:**
   - Detect manifests (`package.json`, `go.mod`, `Cargo.toml`, `pyproject.toml`).
   - Populate `paths.src_globs`, `paths.test_globs`, and `paths.manifest_files`.
6. **Baseline Command Discovery:**
   - Discover `test_cmd` and `lint_cmd`.
   - Run both once to establish `baseline.tests_passing` and record known pre-existing failures in `memory.json`.

## 3. Phase 1: SELECT_AGENTS_AND_UAC
1. **Interactive Agent Selection:** Prompt user using preset heuristics per [Agent Selection Rule](./agent_selection_rule.md).
2. **UAC Formulation:** Draft `uac.md` with numbered testable criteria (`UAC-1`, `UAC-2`).
   - For bugfixes: `UAC-1` MUST be the exact symptom and reproduction command.
3. **UAC Freeze:** Hash `uac.md` via `git hash-object` and freeze. UAC modifications require user-approved amendment.

## 4. Phase 2: ENV_PROFILE (Manager Only)
Generate `.agent/tasks/<task_id>/env_profile.md` recording:
- Runtime & package manager versions (`node -v`, `go version`, etc.).
- Operating system environment.
- Test and lint commands and baseline output.
- Manifest and lockfile state.

## 5. Phase 3: Research Phase
Bifurcated based on selected `research_mode`:
### Route A: Investigator (Bugfix, Internal Feature, Refactor)
- **Owner:** Researcher if enabled, otherwise Tech Lead.
- **Tools:** Grep, LSP, `git log -S`, `git blame`, running reproduction command. Strictly **NO WEB SEARCH**.
- **Output:** `.agent/tasks/<task_id>/root_cause_r1.md` covering:
  1. Symptom & exact reproduction command.
  2. Root cause (`file:line` and call path).
  3. Evidence (log lines, failing output, blame commit).
  4. Blast radius (callers and affected files from grep/LSP).
  5. Fix options (max 2, risk assessment).
  6. Regression test specification.
  7. Confidence level (`HIGH`, `MEDIUM`, `LOW`).
  8. `interface_change` flag (`true` or `false`).
- **Loop Cap:** 1 round (2 if confidence is `LOW`). Unresolved gap $\to$ `ESCALATE_TO_USER`.

### Route B: Tech Evaluator (New or Upgraded Dependency)
- **Owner:** Researcher with web search enabled, scoped strictly to the named package.
- **Output:** `.agent/tasks/<task_id>/research_r<N>.md` with ROI table: necessity ($< 50$ LOC native check), maintenance, license, CVE count, bundle size.
- **Tech Lead Review:** Devil's Advocate critique.
- **USER_RESEARCH_APPROVAL:** Present debate summary with artifact paths and hashes. Require explicit User approval before advancing.
- **Loop Cap:** 3 rounds. Unresolved blockers $\to$ `ESCALATE_TO_USER`.

## 6. Phase 4: DEP_SETUP (Manager Only)
- Executed ONLY if an approved external package exists.
- Manager installs pinned package, runs security audit (`npm audit`, `cargo audit`, `pip-audit`), and commits as `manager:dep_setup`.
- Tag: `deps-frozen-<task_id>`. Later diffs in manifest/lockfiles are violations.

## 7. Phase 5: CONTRACT_PHASE (Only if interface_change is true)
1. Dev drafts interfaces and skeleton stubs in `src/` throwing not-implemented errors.
2. Tech Lead reviews contract.
3. Contract is approved together with plans at `USER_PLAN_APPROVAL`.
4. Tag: `contract-frozen-<task_id>`.

## 8. Phase 6: PLANNING_LOOP (Cap 3 Rounds)
Sequential drafting inside each round:
1. `DEV_PLAN_DRAFT` (Senior Dev): `dev_plan_r<N>.md` with components, signatures, file list (must match `src_globs`), edge cases.
2. `TESTER_PLAN_DRAFT` (QA, or Dev if QA is off): `test_plan_r<N>.md` with UAC test matrix, boundary/negative cases, file list (must match `test_globs`), and tags (`new` vs `characterization`).
3. `PLAN_REVIEW` (Tech Lead): `review_planning_r<N>.md` with evidence-backed issues.
4. `PLAN_TRIAGE` (Manager):
   - Blockers require verifiable evidence per [Evidence Rule](./evidence_rule.md).
   - Run Reference Check (Section 9.4 of Git Guard Rule).
   - If contract stubs are flawed, trigger `AMEND_CONTRACT`.
5. `USER_PLAN_APPROVAL`: Present plans, critiques, artifact hashes, and contract. User approves or says revise. Lock agent selection upon approval.

## 9. Phase 7: TEST_AUTHORING, RED_CHECK, TEST_FREEZE
- **Owner:** QA (or Dev in a separate commit if QA is off). Dev does not touch `src/`.
- Write tests matching `test_globs`. Tag each `new` or `characterization`.
- Run native red-check per [Dynamic Harness Rule](./dynamic_harness_rule.md).
- Commit: `git commit -m "test(qa): add red tests"`.
- Tag: `tests-frozen-<task_id>`.

## 10. Phase 8: IMPLEMENTATION (Senior Dev)
- Implement code strictly within `src_globs`.
- Run frozen tests until all pass green.
- If a test expectation is wrong, Dev CANNOT modify tests directly; Dev files entry in `disputes.md` to trigger [Test Dispute Protocol](./dispute_protocol.md).
- Run mutation sanity check.
- Commit: `git commit -m "feat(dev): green implementation"`.

## 11. Phase 9: CODE_REVIEW, LOCAL_TEST_GATE, HUMAN_APPROVAL
1. `CODE_REVIEW` (Tech Lead): Full diff of task branch against `base_commit`.
2. `LOCAL_TEST_GATE` (Manager): Run `test_cmd` and `lint_cmd`. Compare against baseline.
3. Failures route to `FIX_LOOP` (Cap 3). Code defects to Dev, test defects to QA, lint to Dev.
4. `HUMAN_APPROVAL`: Present diff summary, test/lint results, low-risk items, budget proxies, artifact hashes.
   - Manager never pushes or merges to main branch without explicit user command.
   - Rejection enters `FIX_LOOP` or `ABORTED`.

## 12. Side States
- `FIX_LOOP`: Cap 3 rounds. Re-runs diff guard and test gate on each turn.
- `TEST_DISPUTE`: Cap 2 rounds. Tech Lead arbitrates using UAC.
- `AMEND_CONTRACT`: Cap 1 round. Dev drafts amendment, Tech Lead reviews, User approves.
- `ESCALATE_TO_USER`: Terminal escalation state when any loop hits its cap with open blockers.
- `ABORTED`: Clean exit on user abort or unrecoverable invariant failure.
