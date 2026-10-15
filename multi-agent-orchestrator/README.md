# Multi-Agent Software Engineering Orchestrator Plugin (v6.2)

A host-native Antigravity plugin coordinating specialized subagents (`Senior Dev`, `Tech Lead`, `QA`, `Researcher`) using dynamic agent selection, mechanical per-turn git guards, evidence-backed review loops, and sequential red-to-green testing.

---

## What's New in Architecture v6.2

1. **Dynamic Agent Selection & Presets:**
   - **`Quick` (Dev + Tech Lead):** For small, low-risk single-file edits.
   - **`Bugfix` (Dev + Tech Lead + QA):** Fixes a defect with a reproduction test. External web search is OFF.
   - **`Feature` (Dev + Tech Lead + QA + Researcher as Investigator):** For internal features or refactoring.
   - **`Dependency` (Dev + Tech Lead + QA + Researcher as Tech Evaluator):** Scoped web search, license/CVE audits, and $< 50$ LOC necessity check.
2. **Absorption Rules:**
   - If QA is OFF, Senior Dev writes tests in a separate commit *before* modifying code, frozen after red-check.
   - If Researcher is OFF, Tech Lead writes a codebase Root Cause Report.
3. **Investigator vs Tech Evaluator Routes:**
   - Investigator mode focuses strictly on internal codebase reconnaissance (`git log -S`, `git blame`, grep, LSP) with cap 1.
   - Tech Evaluator mode surveys third-party packages with cap 3.
4. **Mechanical Anti-Hallucination Reference Check:**
   - Every file named in a plan must exist in `git ls-files`; every symbol must exist via `git grep -n`. Missing references trigger an automatic `BLOCKER`.
5. **Anti-Sycophancy Evidence Standard:**
   - Tech Lead `BLOCKER`s must cite concrete `file:line`, CVE IDs, or reproduction commands. Speculative claims are auto-downgraded to `LOW_RISK`.
6. **Side States with Defined Caps:**
   - `FIX_LOOP` (cap 3), `TEST_DISPUTE` (cap 2), `AMEND_CONTRACT` (cap 1), `ESCALATE_TO_USER`, and `ABORTED`.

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
2. **Phase 1 (Pre-Flight & Baseline):** Detects project environment. Uncommitted files are safely handled without blocking or forcing commits.
3. **Phase 2 (Agent Selection):** You choose the agent team (e.g., Quick, Bugfix with QA, Investigation only, or Full Team).
4. **Subagents Orchestration:** The Manager dispatches `Senior Dev`, `Tech Lead`, `QA`, and `Researcher` via `invoke_subagent` under strict git diff guards. The Manager never touches code directly.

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
