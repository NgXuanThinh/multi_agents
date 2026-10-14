# Multi-Agent Software Engineering Architecture (v6.1 - Revised)
## Comprehensive Implementation Plan & Operational Blueprint

*Host-Native Antigravity Orchestration • Zero Foreign Runtime Dependencies • Stack-Adaptive Polyglot Harnessing • Deterministic Git-Branch Guarding • Strict Evidence-Backed Review Loops*

---

## 1. Executive Summary & Design Principles

This operational blueprint implements **Architecture v6.1** natively within **Google Antigravity**. It incorporates critical architectural hardening across loop termination, git branch isolation, polyglot glob detection, dependency vetting, and human-in-the-loop gates.

### Core Principles:
1. **Host-Native Session Orchestrator (Manager as Main Agent):** The main Antigravity session acts as `Manager`. It manages state transitions, runs git operations, coordinates subagents (`invoke_subagent`), and triages review findings. No external MCP server is used.
2. **Skill-Scoped Encapsulation (Zero Workspace Pollution):** To prevent Antigravity from automatically injecting rules into normal, non-multi-agent chat sessions, all orchestrator rules and subagent profiles are strictly encapsulated inside the skill folder (`skills/multi-agent-orchestrator/`).
3. **Explicit Trigger Only (`@[multi-agent-orchestrator]`):** The multi-agent pipeline is dormant by default. It activates **only** when explicitly tagged in the prompt (e.g. `@[multi-agent-orchestrator]`). Standard user requests execute as normal single-agent turns.
4. **Task Branch & Git CLI State Isolation:** Every task executes on an isolated git branch (`agent/<task_id>`). Per-role commits (`git commit -m "<role>:<phase>"`) guarantee deterministic diff attribution, untracked file visibility, and clean rollbacks without foreign runtime scripts.
5. **Polyglot Path Globs (No Hardcoded Paths):** At task boot (`ENV_PROFILE`), the system detects project file patterns (e.g., Go `*_test.go`, Rust `#[cfg(test)]`, JS `*.test.ts`, Python `tests/`) and stores them as `paths.src_globs` and `paths.test_globs`.
6. **Sequential Red-to-Green Execution:** QA writes tests and proves a deterministic assertion failure against skeleton stubs *first*. Test files are hashed and committed before Senior Dev begins green implementation.
7. **Manager-Owned Dependency Setup (`DEP_SETUP`):** Approved dependencies are installed and audited (`npm audit`, `cargo audit`, `pip-audit`) exclusively by the Manager before drafting contracts.
8. **Evidence-Backed Devil's Advocate:** Tech Lead critiques must cite concrete evidence (`file:line`, CVE ID, or reproduction). Unsubstantiated claims are auto-downgraded to `LOW_RISK`.
9. **Strict Loop Caps & Formal Failure Paths:** Research, Planning, and Code Fix loops are independently capped at 3 rounds. Unresolved blockers after Round 3 route directly to `ESCALATE_TO_USER` or `ABORTED`.
10. **Mandatory User Approval Gates (HITL):** User must explicitly review and approve the research proposal (after `RESEARCH_TRIAGE`) and implementation plan (after `PLAN_TRIAGE`) before downstream execution starts.

---

## 2. Directory Structure & File Layout

All orchestration logic lives inside `skills/multi-agent-orchestrator/`, ensuring zero rules leak into normal chat:

```text
<project-root>/
├── .gitignore                          # Must include: .agent/tasks/
├── .agent/
│   ├── config.json                     # System configuration & feature flags
│   └── tasks/                          # Per-task runtime scratchpads (gitignored)
│       └── <task_id>/
│           ├── memory.json             # State machine, loop counters, blocker registry
│           ├── env_profile.json        # Runtime versions, test runners, git base commit
│           ├── uac.md                  # Hashed and frozen user acceptance criteria
│           ├── research_r<N>.md        # Versioned research proposals
│           ├── dev_plan_r<N>.md        # Versioned dev implementation plans
│           ├── test_plan_r<N>.md       # Versioned QA test plans
│           ├── review_r<N>.md          # Versioned Tech Lead Devil's Advocate critiques
│           ├── disputes.md             # Test-vs-code dispute resolution log
│           ├── role_summaries/         # Condensed logs: researcher, dev, qa, lead
│           └── generated_harness/      # Native project verification scripts
└── skills/
    └── multi-agent-orchestrator/
        ├── SKILL.md                    # Main Antigravity Skill entrypoint
        ├── rules/                      # Orchestrator rules (loaded ONLY when skill is active)
        │   ├── manager_protocol.md     # State machine transitions, loop counters, triage
        │   ├── git_guard_rule.md       # Branch isolation, commit attribution, diff checking
        │   ├── memory_schema.md        # memory.json schema & update invariants
        │   ├── dynamic_harness_rule.md # Stack detection, red-check invariants, mutation check
        │   ├── dispute_protocol.md     # Dev vs QA contract/test deadlock resolution
        │   └── evidence_rule.md        # Evidence requirements for BLOCKER classification
        └── profiles/                   # Specialized subagent system prompts
            ├── researcher.md           # Web search, CVE audit, <50 LOC ROI check
            ├── tech_lead.md            # Evidence-backed Devil's Advocate
            ├── senior_dev.md           # Implementation plan, src/ implementation
            └── qa.md                   # Characterization & new tests, native red-check
```

---

## 3. Comprehensive State Machine

```text
                           [USER PROMPT with @[multi-agent-orchestrator]]
                                                 │
                                                 ▼
                                        PHASE 0: PRE-FLIGHT
                               (Clean git tree check, branch agent/<id>,
                                 ENV_PROFILE, detect src/test globs)
                                                 │
                                                 ▼
                                       PHASE 1: UAC_CONFIRM
                                     (Lock criteria in uac.md)
                                                 │
                                                 ▼
             ┌─────────────────────────► RESEARCH_DRAFT (Researcher)
             │                                   │
             │                                   ▼
        RESEARCH_LOOP                    RESEARCH_REVIEW (Tech Lead Devil's Advocate)
         (Max 3 rds)                             │
             │                                   ▼
             │                           RESEARCH_TRIAGE (Manager: Blocker verification)
             │                                   │
             └── Blockers & Round < 3 ───────────┤ (Round == 3 & Blocker -> ESCALATE_TO_USER)
                                                 │
                                                 ▼
                                      USER_RESEARCH_APPROVAL
                                  (Manager presents debate summary)
                                                 │ (User Approved)
                                                 ▼
                                             DEP_SETUP
                             (Manager installs & audits dependencies;
                                  commits lockfile to task branch)
                                                 │
                                                 ▼
                                         CONTRACT_SKELETON
                             (Dev drafts stubs, QA verifies contract;
                                  commit & tag: contract-frozen)
                                                 │
                                                 ▼
             ┌─────────────────────────► DEV_PLAN_DRAFT (Senior Dev writes src plan)
             │                                   │
             │                                   ▼
             │                           TESTER_PLAN_DRAFT (QA writes test plan)
        PLANNING_LOOP                            │
         (Max 3 rds)                             ▼
             │                           PLAN_REVIEW (Tech Lead Devil's Advocate)
             │                                   │
             │                                   ▼
             │                           PLAN_TRIAGE (Manager: Blocker verification)
             │                                   │
             └── Blockers & Round < 3 ───────────┤ (Round == 3 & Blocker -> ESCALATE_TO_USER)
                                                 │
                                                 ▼
                                        USER_PLAN_APPROVAL
                                  (Manager presents debate summary)
                                                 │ (User Approved)
                                                 ▼
                                          QA_RED_EXECUTION
                             (QA writes tests, runs red-check against stubs;
                                   commit & tag: tests-frozen)
                                                 │
                                                 ▼
                                       DEV_GREEN_EXECUTION
                             (Dev implements src/ until tests pass green;
                                     runs mutation sanity check)
                                                 │
                                                 ▼
                                         DIFF_GUARD_CHECK
                             (Manager verifies per-role commit history & globs)
                                                 │
                                                 ▼
                                            CODE_REVIEW
                                  (Tech Lead full diff review)
                                                 │
                                                 ▼
                                          LOCAL_TEST_GATE
                                 (Full project test suite & linters)
                                                 │
                                   ┌─────────────┴─────────────┐
                                   ▼ (Failures)                ▼ (Passed)
                               FIX_LOOP (Max 3)         HUMAN_APPROVAL
                             (Dev/QA fix, re-guard)            │
                                                               ▼
                                                      MERGE to original branch
```

---

## 4. Detailed Phase Protocols & Bug Fixes

### Phase 0: Pre-Flight & Environment Profile (`ENV_PROFILE`)
1. **Clean Tree Invariant:** Manager runs `git status --porcelain`. If untracked or modified files exist, Manager aborts:
   > *"Error: Workspace has uncommitted changes. Please commit or stash changes before running the multi-agent orchestrator."*
2. **Gitignore Verification:** Manager confirms `.agent/tasks/` is present in `.gitignore`. If missing, appends it and commits.
3. **Task Branch Creation:**
   ```bash
   git checkout -b agent/<task_id>
   ```
4. **Environment Profiling (`env_profile.json`):**
   - Detect project ecosystem manifests (`package.json`, `go.mod`, `Cargo.toml`, `pyproject.toml`).
   - Run runtime version checks: `node -v`, `go version`, `cargo --version`, `python --version`.
   - Store detected globs:
     * **Node/TS:** `src_globs: ["src/**", "!**/*.test.*"]`, `test_globs: ["tests/**", "**/*.test.*", "**/__tests__/**"]`.
     * **Go:** `src_globs: ["**/*.go", "!**/*_test.go"]`, `test_globs: ["**/*_test.go"]`.
     * **Rust:** `src_globs: ["src/**/*.rs"]`, `test_globs: ["tests/**/*.rs", "src/**/*.rs:cfg(test)"]`.
     * **Python:** `src_globs: ["src/**", "app/**"]`, `test_globs: ["tests/**", "test_*.py"]`.
5. **Memory Initialization:** Manager creates `.agent/tasks/<task_id>/memory.json`.

---

### Phase 1: UAC_CONFIRM
* Manager extracts explicit user acceptance criteria, writes to `.agent/tasks/<task_id>/uac.md`, records its SHA-256 hash in `memory.json`, and freezes it.

---

### Phase 2: RESEARCH_LOOP (Strict Loop-Scoped Cap: 3 Rounds)
* **Loop Counter Tracking:** Uses `memory.json -> loops.research.round`. Initialized to 1 on loop entry.
* **Symbol Grounding Rule:** Every symbol or file cited by the Researcher must exist in `env_profile.json` or be verified via `git ls-files` / LSP.
* **Mandatory ROI Gate (< 50 LOC):** Researcher must evaluate whether the requirement can be solved natively in $< 50$ LOC without an external package.
* **Review Cycle:**
  1. `RESEARCH_DRAFT`: Researcher writes proposal to `research_r<N>.md`.
  2. `RESEARCH_REVIEW`: Tech Lead reviews as Devil's Advocate, writing to `review_r<N>.md`.
  3. `RESEARCH_TRIAGE`:
     - Tech Lead claims must cite evidence (`file:line`, CVE ID, or reproduction). Unbacked claims are downgraded to `LOW_RISK`.
     - If blockers exist and `round < 3`: Manager increments `loops.research.round += 1` and commands Researcher to resolve specific `issue_id`s.
     - Before Round 3 Draft: Manager injects the Critical Final-Round Warning.
     - If blockers remain after Round 3: Transition to `ESCALATE_TO_USER`.
  4. `USER_RESEARCH_APPROVAL`: Manager halts, presents the debate summary (Researcher proposal, Tech Lead counter-arguments, resolution), and waits for explicit User approval.

---

### Phase 3: DEP_SETUP & CONTRACT_SKELETON
1. **Dependency Installation (`DEP_SETUP`):**
   - Executed **strictly by the Manager**.
   - Manager runs native package install command (`npm install <pkg>@<ver>`, `cargo add`, etc.).
   - Manager runs security audit: `npm audit`, `cargo audit`, or `pip-audit`.
   - Manager stages and commits: `git commit -am "chore(deps): add approved dependencies"`.
2. **Contract Skeleton:**
   - Senior Dev drafts interface definitions and stubs.
   - QA creates contract verification script in `generated_harness/verify_contract.<ext>`.
   - Contract verification passes $\to$ Manager commits and tags:
     ```bash
     git commit -am "feat(contract): freeze contract skeleton"
     git tag contract-frozen
     ```

---

### Phase 4: PLANNING_LOOP (Sequential Dev $\to$ QA $\to$ Review)
* **Loop Counter Tracking:** Uses `memory.json -> loops.planning.round`. Initialized to 1 on loop entry.
* **Step 4A (`DEV_PLAN_DRAFT`):** Senior Dev writes implementation plan to `dev_plan_r<N>.md` (components, public APIs, algorithms, exact `src_globs` files).
* **Step 4B (`TESTER_PLAN_DRAFT`):** QA reads Dev plan, writes test plan to `test_plan_r<N>.md`:
  - Splits tests into:
    * `characterization`: Legacy tests that **must pass** on skeleton.
    * `new`: Feature tests that **must fail** on skeleton with assertion errors.
  - Lists exact `test_globs` files.
* **Step 4C (`PLAN_REVIEW` & `PLAN_TRIAGE`):**
  - Tech Lead audits for race conditions, over-engineering, breaking changes, and vacuous test definitions.
  - Contract Amendment Check: If planning reveals contract stubs are wrong, triggers `AMEND_CONTRACT` (costs 1 planning round, updates contract, re-tags `contract-frozen`).
  - Round capping: Round increments up to 3; escalation on round 3 failure.
* **Step 4D (`USER_PLAN_APPROVAL`):** Manager presents debate summary (Dev plan, QA test matrix, Lead critiques) and waits for explicit User approval.

---

### Phase 5: Sequential Execution (Red $\to$ Green)

#### Step 5A: QA_RED_EXECUTION
1. QA writes test files strictly matching `paths.test_globs`.
2. QA writes native red-check runner in `generated_harness/run_red_check.<ext>`.
3. **Deterministic Red Validation:**
   - Characterization tests run: MUST PASS (exit code 0).
   - New tests run: MUST FAIL with assertion error (`AssertionError`, `expect().toBe()`, `panic: assert`).
   - Rejects: Syntax errors, missing modules, compilation errors, or exit code 0.
4. Manager commits and tags tests:
   ```bash
   git add -A && git commit -m "test(qa): add red test suite"
   git tag tests-frozen
   ```

#### Step 5B: DEV_GREEN_EXECUTION
1. Senior Dev implements functional code strictly matching `paths.src_globs`.
2. Dev runs project test runner until all tests pass green.
3. **Mutation Sanity Check:** Dev intentionally flips one conditional logic statement in `src/`. At least one test MUST fail. Dev reverts the mutation.
4. Manager commits implementation:
   ```bash
   git add -A && git commit -m "feat(dev): green implementation"
   ```

#### Test Dispute Protocol (`TEST_DISPUTE`):
If Dev demonstrates that a test has an impossible expectation or invalid mock:
- Dev writes evidence to `disputes.md`.
- Tech Lead arbitrates. If test is flawed, QA updates the test file.
- Red-check is re-run on modified tests; tests are re-tagged `tests-frozen`.

---

### Phase 6: DIFF_GUARD_CHECK (Per-Role Commit Audit)
Before advancing to code review, Manager verifies the commit log on `agent/<task_id>`:
```bash
# Verify QA commits touched only test globs
git diff --name-only <contract-frozen-tag>..tests-frozen

# Verify Dev commits touched only src globs
git diff --name-only tests-frozen..HEAD
```
If Dev touched test files or QA touched src files:
- Manager runs `git reset --hard HEAD~1` and commands the subagent to re-do the work within bounds.

---

### Phase 7: CODE_REVIEW & LOCAL_TEST_GATE
1. **Code Review:** Tech Lead reviews diff `contract-frozen..HEAD` for security, edge cases, and documentation.
2. **Local Test Gate:** Manager runs project test suite, linters, and typecheckers via terminal.
3. **`FIX_LOOP` (Max 3 rounds):**
   - If linter/code review fails $\to$ Senior Dev assigned to fix.
   - If test fixture fails $\to$ QA assigned to fix.
   - Loop counter `loops.code_fix.round` tracked in `memory.json`.
   - Diff guard and test gate re-run after each fix. If unresolved after 3 rounds $\to$ `ESCALATE_TO_USER`.

---

### Phase 8: HUMAN_APPROVAL & MERGE
1. Manager presents full diff, summary of tests passed, and token expenditure to User.
2. Upon user confirmation:
   ```bash
   git checkout <original_branch>
   git merge --ff-only agent/<task_id>  # or standard merge
   git branch -d agent/<task_id>
   ```

---

## 5. Specifications for Files Inside `skills/multi-agent-orchestrator/`

All rules and profiles are stored inside the skill directory, isolated from general chat sessions.

---

### 5.1 `skills/multi-agent-orchestrator/SKILL.md`

```markdown
---
name: multi-agent-orchestrator
description: >-
  Host-native multi-agent software engineering orchestrator (Architecture v6.1 Revised).
  CRITICAL ACTIVATION RULE: Activate this skill ONLY when the user explicitly tags 
  or mentions it with @[multi-agent-orchestrator] or @multi-agent-orchestrator in their prompt. 
  For all standard coding requests without this tag, do NOT activate this skill and respond normally.
---

# Multi-Agent Software Engineering Orchestrator (v6.1 Revised)

You are the Host Session Manager in Google Antigravity. When activated by `@[multi-agent-orchestrator]`, you orchestrate Subagents (Researcher, Tech Lead, Senior Dev, QA) using branch-isolated execution, strict evidence-backed reviews, and sequential red-to-green testing.

## Orchestration Flow
1. **Pre-Flight (Phase 0):** Verify clean git tree, create task branch `agent/<task_id>`, profile environment, and detect path globs.
2. **UAC Confirm (Phase 1):** Lock criteria in `uac.md`.
3. **Research Loop (Phase 2):** Max 3 rounds. Enforce < 50 LOC necessity check. User approves proposal at `USER_RESEARCH_APPROVAL`.
4. **Dependency Setup & Contract (Phase 3):** Manager installs packages and audits CVEs. Dev stubs skeleton; QA verifies contract. Tag `contract-frozen`.
5. **Planning Loop (Phase 4):** Sequential Dev plan -> QA test plan -> Tech Lead critique -> Manager triage. Max 3 rounds. User approves plan at `USER_PLAN_APPROVAL`.
6. **Execution (Phase 5):** Sequential: QA writes red tests (tag `tests-frozen`) -> Dev implements green code -> Mutation sanity check.
7. **Guard & Review (Phase 6 & 7):** Manager verifies per-role commit diffs against globs. Tech Lead reviews diff. Run test gate. If failed, enter `FIX_LOOP` (max 3).
8. **Merge (Phase 8):** Present final summary to User, merge branch.
```

---

### 5.2 `skills/multi-agent-orchestrator/rules/memory_schema.md`

```markdown
# Memory Schema (`.agent/tasks/<task_id>/memory.json`)

```json
{
  "task_id": "TASK-101",
  "task_branch": "agent/TASK-101",
  "base_commit": "e5f2a1b",
  "current_phase": "UAC_CONFIRM",
  "execution_mode": "full",
  "loops": {
    "research": { "round": 1, "max_rounds": 3 },
    "planning": { "round": 1, "max_rounds": 3 },
    "code_fix": { "round": 1, "max_rounds": 3 }
  },
  "paths": {
    "src_globs": ["src/**", "!**/*.test.*"],
    "test_globs": ["tests/**", "**/*.test.*"]
  },
  "uac_hash": "a1b2c3d4e5...",
  "open_blockers": [],
  "token_budget": {
    "max_allowed": 150000,
    "consumed_total": 0,
    "breakdown_by_role": {
      "manager": 0, "researcher": 0, "tech_lead": 0, "senior_dev": 0, "qa": 0
    }
  }
}
```

## Update Invariants
1. `loops.<phase>.round` increments ONLY when Manager rejects a review and commands revision.
2. Sub-phase steps (e.g. `DEV_PLAN_DRAFT` -> `TESTER_PLAN_DRAFT`) DO NOT reset loop counters.
3. When `loops.<phase>.round == 3`, Manager injects the critical final warning.
4. If blockers remain after round 3 review, transition to `ESCALATE_TO_USER`.
```

---

### 5.3 `skills/multi-agent-orchestrator/rules/evidence_rule.md`

```markdown
# Evidence Rule for Tech Lead Critiques

## 1. Blocker Validity Requirements
Every finding tagged `BLOCKER` by the Tech Lead MUST include verifiable evidence:
- **Code Flaw:** Concrete `file_path:line_number` and reproduction scenario.
- **Dependency Risk:** CVE ID with advisory link or unmaintained commit history.
- **Contract Break:** Specific function signature diff violating `contracts/`.
- **Vacuous Test:** Demonstration that test passes unconditionally without asserting behavior.

## 2. Automatic Downgrade
If the Tech Lead tags an issue as `BLOCKER` without citing concrete evidence, the Manager must automatically downgrade it to `LOW_RISK`. Speculative criticisms do not block progression.
```

---

### 5.4 `skills/multi-agent-orchestrator/rules/git_guard_rule.md`

```markdown
# Git Branch & Per-Role Diff Guard Rule

## 1. Task Branch Isolation
All agent work occurs on `agent/<task_id>`. The main workspace branch is never modified directly.

## 2. Per-Role Commit Protocol
After each subagent turn, Manager stages and commits:
- QA Red Tests: `git add -A && git commit -m "test(qa): add red tests"`
- Dev Implementation: `git add -A && git commit -m "feat(dev): green implementation"`

## 3. Glob Boundary Enforcement
Manager runs:
```bash
git diff --name-only HEAD~1
```
- QA commits must match `paths.test_globs`.
- Dev commits must match `paths.src_globs`.
If unauthorized files are modified, Manager rolls back with `git reset --hard HEAD~1` and commands the subagent to re-do the work within permitted globs.
```

---

### 5.5 `skills/multi-agent-orchestrator/rules/dynamic_harness_rule.md`

```markdown
# Dynamic Polyglot Harness & Red-Check Rules

## 1. Test Separation
- `characterization` tests: Verify existing behavior; MUST PASS on skeleton.
- `new` tests: Verify new requirements; MUST FAIL on skeleton.

## 2. Valid Red Invariants
New tests run against skeleton stubs:
- **Valid Red:** Exits with non-zero specifically due to an assertion failure.
- **Invalid Red (Reject):** Exits with syntax error, module import error, compiler error, or exit code 0.

## 3. Mutation Sanity Check
After Senior Dev achieves green, Dev must flip one condition in `src/`.
At least one test MUST fail. Dev reverts the flip before committing.
```

---

### 5.6 `skills/multi-agent-orchestrator/rules/dispute_protocol.md`

```markdown
# Test-vs-Code Dispute Protocol

If Senior Dev determines a failing test has an erroneous expectation or invalid mock:
1. Dev logs the dispute in `.agent/tasks/<task_id>/disputes.md` with:
   - Failing test name and file.
   - Code snippet showing why the test expectation contradicts the approved contract or UAC.
2. Tech Lead arbitrates:
   - If Dev is right: QA updates the test file; Manager re-runs red check on modified test.
   - If QA is right: Dev corrects implementation.
```

---

### 5.7 Profiles (`skills/multi-agent-orchestrator/profiles/`)

* **`researcher.md`:** Web search, CVE audit, license compliance, `< 50 LOC` necessity check, writes to `research_r<N>.md`.
* **`tech_lead.md`:** Evidence-backed Devil's Advocate, issues tagged `[issue_id] [BLOCKER|LOW_RISK]` with mandatory evidence, writes to `review_r<N>.md`.
* **`senior_dev.md`:** Skeleton authoring, writes `dev_plan_r<N>.md` matching `src_globs`, implements green code, runs mutation check.
* **`qa.md`:** Writes `test_plan_r<N>.md` (characterization vs new), writes tests matching `test_globs`, generates native red-check runner, validates assertion failures.

---

## 6. Implementation Action Plan

1. **Step 1: Repository Hygiene**
   - Ensure `.gitignore` contains `.agent/tasks/`.
   - Create `.agent/config.json`.
2. **Step 2: Create Host Skill Directory**
   - Create `skills/multi-agent-orchestrator/`.
   - Write `SKILL.md`.
3. **Step 3: Create Skill-Scoped Rules**
   - Write `manager_protocol.md`, `git_guard_rule.md`, `memory_schema.md`, `dynamic_harness_rule.md`, `evidence_rule.md`, and `dispute_protocol.md` in `skills/multi-agent-orchestrator/rules/`.
4. **Step 4: Create Subagent Profiles**
   - Write `researcher.md`, `tech_lead.md`, `senior_dev.md`, and `qa.md` in `skills/multi-agent-orchestrator/profiles/`.
5. **Step 5: End-to-End Test Execution**
   - Run a test task using `@[multi-agent-orchestrator] <task_description>`.
   - Verify clean tree check, branch creation, sequential red-green execution, per-role git diff validation, and user approval gates.
