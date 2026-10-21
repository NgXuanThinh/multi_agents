# Multi-Agent Software Engineering Orchestrator Plugin (v6.2)

A host-native Antigravity plugin coordinating specialized subagents (`Senior Dev`, `Tech Lead`, `QA`, `Researcher`) using dynamic agent selection, mechanical per-turn git guards, evidence-backed review loops, and sequential red-to-green testing.

---

## What's New in Architecture v6.2

1. **Strict Separation of Duties (No Conflict of Responsibilities):**
   - **`Senior Dev` (Mandatory):** Strictly responsible for code planning (`dev_plan_r<N>.md`), interfaces, and production implementation. **Senior Dev is NOT a tester and never writes tests or test plans.** When Researcher is absent, Senior Dev assumes codebase investigation duties with Web Search access.
   - **`QA` (Mandatory):** Exclusively responsible for test planning (`test_plan_r<N>.md`), test fixtures, regression tests, and red-check execution.
   - **`Tech Lead` (Mandatory):** Adversarial critic, evidence auditor, and dispute arbitrator between Dev and QA.
   - **`Researcher`** (Only Optional Agent): Internal codebase root cause reconnaissance (Investigator) or third-party package evaluation (Tech Evaluator) with Web Search enabled for error signatures, official docs, and packages.

2. **Phase 0 Requirements Verification Gate:**
   - Zero tool calls, zero git changes before restating problem understanding, scope, and receiving explicit user approval.
3. **Mechanical Anti-Hallucination Reference Check:**
   - Differentiated checks: files to `Modify` must exist in `git ls-files`; files to `Create` must NOT exist (collision check); symbols must exist via `git grep -n`. Missing references trigger an automatic `BLOCKER`.
4. **Anti-Sycophancy Evidence Standard:**
   - Tech Lead `BLOCKER`s must cite concrete `file:line`, CVE IDs, or reproduction commands. Speculative claims or over-engineering are non-blocking `ADVISORY` / `LOW_RISK`.
5. **Side States with Defined Caps:**
   - `FIX_LOOP` (cap 3), `TEST_DISPUTE` (cap 2), `AMEND_CONTRACT` (cap 1), `ESCALATE_TO_USER`, and `ABORTED`.
6. **Subagent Cognitive Continuity & Reuse:**
   - Core subagents are spawned once in Phase 2 and reused across all subsequent phases using `send_message`. Eliminates token waste and context amnesia (only 3 core agents active).
7. **Zero-Empty-Content Pre-Modal Briefings:**
   - Dialogs (`ask_question`) cannot be called with empty text; full Markdown briefings (problem breakdown in Phase 0, plan comparison tables in Phase 7) are always rendered in visible chat before requesting approval.
8. **Token & Cost Optimization Layer (v6.3):**
   - **CLI State Automation:** Helper script `transition_state.ps1` executes state transitions, artifact SHA1 hashing, and event logging in a single command, cutting 25+ manual LLM JSON editing steps.
   - **Model Tiering:** Tech Lead runs on `Model: 'pro'` for adversarial review; QA and Senior Dev run on `Model: 'flash'` for execution, slashing financial costs by >70%.
   - **Direct Profile Injection:** Role definitions are injected directly at spawn with an anti-self-discovery directive, preventing wasted file exploration turns. Compact delta payloads are used for all subsequent `send_message` handoffs.

---


## Installation

### Option 1: Install into a Specific Project (Project-Scoped)
To add this plugin to a target project repository:
```cmd
.\install.cmd -TargetProject "D:\Path\To\YourProject"
```
*(Or in PowerShell: `powershell -ExecutionPolicy Bypass -File .\install.ps1 -TargetProject "D:\Path\To\YourProject"`)*

### Option 2: Install Globally (Machine-Wide)
To make this plugin available across **all** projects on your machine:
```cmd
.\install.cmd -Global
```

---

## How to Use

Invoke the orchestrator using the slash command or tag:

```text
/multi-agent-orchestrator <your request>
```

### What Happens Next:
1. **Phase 0 (Requirements Verification):** The Manager restates its understanding of your problem, scope, deliverables, and asks any clarifying questions. **No code or tools are run until you approve.**
2. **Phase 1 (Pre-Flight & Baseline):** Detects project environment. Uncommitted files are safely handled without blocking or forcing commits. Excludes `.agent/tasks/` via `.git/info/exclude`.
3. **Phase 2 (Agent Selection):** You choose the agent team (Standard Team, Full Team, or Investigation Only) via interactive modal.
4. **Subagents Orchestration:** The Manager dispatches `Senior Dev`, `Tech Lead`, `QA`, and optionally `Researcher` via `invoke_subagent` under strict git diff guards. The Manager never touches code directly.


## File Structure

```text
multi-agent-orchestrator/
├── plugin.json                          # Plugin Manifest (v6.2.0)
├── README.md                            # Documentation
└── skills/
    └── multi-agent-orchestrator/
        ├── SKILL.md                     # Skill Entrypoint
        ├── rules/                       # Orchestration rules
        │   ├── manager_protocol.md      # State machine lifecycle & approval gates
        │   ├── agent_selection_rule.md  # Presets, absorption table, selection prompt
        │   ├── git_guard_rule.md        # Branch isolation, per-turn commit, diff guard
        │   ├── memory_schema.md         # Task memory & multi-loop counters
        │   ├── dynamic_harness_rule.md  # Polyglot globs & red-check invariants
        │   ├── evidence_rule.md         # Evidence standard for Devil's Advocate
        │   └── dispute_protocol.md      # Dev vs QA dispute resolution
        └── profiles/                    # Subagent system prompts
            ├── researcher.md            # Researcher (Investigator & Tech Evaluator)
            ├── tech_lead.md             # Tech Lead (Model: pro, Evidence gatekeeper)
            ├── senior_dev.md            # Senior Dev (Sequential red-green)
            └── qa.md                    # QA (Regression test & red-check)
```
