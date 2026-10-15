# Multi-Agent Software Engineering Orchestrator Plugin

A host-native Antigravity plugin that coordinates specialized subagents (`Researcher`, `Tech Lead`, `Senior Dev`, `QA`) for robust software engineering workflows.

---

## Key Features

- **Host-Native Orchestration:** Uses the Antigravity main session agent as Manager. Zero external MCP servers required.
- **Explicit Trigger Only:** Remains dormant by default. Activates **only** when tagged with `@[multi-agent-orchestrator]`.
- **Zero Foreign Runtime Dependencies:** Uses native Git CLI and file operations. Works seamlessly on TypeScript, Go, Python, Rust, etc., without requiring foreign language runtimes.
- **Git Branch & Role Isolation:** Isolates every task on an `agent/<task_id>` branch. Stages and commits per role (`test(qa): add red tests`, `feat(dev): green implementation`) to ensure strict file boundary enforcement.
- **Sequential Red-to-Green Execution:** QA writes tests and executes native red-checks first (asserting true failure). Tests are frozen before Senior Dev writes production code.
- **Strict Evidence-Backed Review Loops:** Tech Lead acts as Devil's Advocate. Every `BLOCKER` must cite concrete evidence (`file:line`, CVE ID, or reproduction), or it is auto-downgraded to `LOW_RISK`.
- **Mandatory Human Approval Gates (HITL):** User must review and approve the research proposal (after `RESEARCH_TRIAGE`) and the implementation plan (after `PLAN_TRIAGE`) before execution proceeds.

---

## Installation

### Option 1: Install into a Specific Project (Project-Scoped)
To add this plugin to a target project repository:
```powershell
.\install.ps1 -TargetProject "D:\Path\To\YourProject"
```
This copies the plugin into `<YourProject>/.agents/plugins/multi-agent-orchestrator/` and adds `.agent/tasks/` to the project's `.gitignore`.

### Option 2: Install Globally (Machine-Wide)
To make this plugin available across **all** projects on your machine:
```powershell
.\install.ps1 -Global
```
This installs the plugin into your global Antigravity config (`~/.gemini/config/plugins/multi-agent-orchestrator/`).

---

## How to Use

### 1. Full Pipeline Mode (Default)
In your project chat, explicitly tag the orchestrator:
> `@[multi-agent-orchestrator] Implement OAuth2 login with Google and GitHub`

**Execution Flow:**
1. **Pre-Flight (Phase 0):** Verifies clean Git tree, creates `agent/<task_id>` branch, detects `src_globs` and `test_globs`.
2. **UAC Confirm (Phase 1):** Extracts and freezes acceptance criteria.
3. **Research Loop (Phase 2):** Researcher investigates libraries with a $< 50$ LOC necessity check. Tech Lead critiques.
4. **User Research Approval:** Manager presents debate summary. User approves.
5. **Dependency Setup & Contract (Phase 3):** Manager installs/audits dependencies. Senior Dev stubs interfaces; QA verifies. Commits and tags `contract-frozen`.
6. **Planning Loop (Phase 4):** Sequential Dev plan $\to$ QA test plan $\to$ Tech Lead critique.
7. **User Plan Approval:** Manager presents debate summary. User approves.
8. **Sequential Execution (Phase 5):** QA writes red tests (tagged `tests-frozen`) $\to$ Dev implements green code $\to$ Mutation sanity check.
9. **Diff Guard & Review (Phase 6 & 7):** Manager verifies git diff against globs. Tech Lead reviews diff. Local test gate runs.
10. **Human Approval & Merge (Phase 8):** User approves final diff; branch is merged.

### 2. Lightweight Mode (Fast-Track for Small Bug Fixes)
To skip the research, contract, and planning loops for small tweaks:
> `@[multi-agent-orchestrator] Fix typo in navigation dropdown --lightweight`

---

## File Structure Inside Plugin

```text
multi-agent-orchestrator/
├── plugin.json                          # Plugin Manifest
├── README.md                            # Documentation
└── skills/
    └── multi-agent-orchestrator/
        ├── SKILL.md                     # Skill Entrypoint
        ├── rules/                       # Orchestration rules
        │   ├── manager_protocol.md      # State machine lifecycle & approval gates
        │   ├── git_guard_rule.md        # Branch isolation & diff guard
        │   ├── memory_schema.md         # Task memory & loop counters
        │   ├── dynamic_harness_rule.md  # Polyglot globs & red-check invariants
        │   ├── evidence_rule.md         # Evidence standard for Devil's Advocate
        │   └── dispute_protocol.md      # Dev vs QA dispute resolution
        └── profiles/                    # Subagent system prompts
            ├── researcher.md            # Researcher profile
            ├── tech_lead.md             # Tech Lead profile
            ├── senior_dev.md            # Senior Dev profile
            └── qa.md                    # QA profile
```
