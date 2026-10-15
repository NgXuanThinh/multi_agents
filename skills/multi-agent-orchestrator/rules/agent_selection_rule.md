# Agent Selection, Presets & Absorption Rules (v6.2)

## 1. Agent Groups
| Group | Agent | Role & Duty |
| :--- | :--- | :--- |
| **Required** | `Senior Dev` | **Code Author:** Implementation planning (`dev_plan_r<N>.md`) & production code. NEVER writes tests. |
| **Required** | `QA` | **Test Engineer:** Test planning (`test_plan_r<N>.md`), test authoring, red-check. NEVER writes production code. |
| **Required** | `Tech Lead` | **Devil's Advocate:** Architecture review, blocker evidence verification, dispute arbitrator. |
| **Optional** | `Researcher` | **Reconnaissance:** External technology research or deep codebase root-cause investigation. |
| **Always On** | `Manager` | **Dispatcher & Guard:** Host session coordinator, state tracking, git diff guard. NEVER inspects code. |

## 2. Presets
| Preset | Active Agents | Description |
| :--- | :--- | :--- |
| **`Standard Code Change`** | Senior Dev, Tech Lead, QA | Default for all bugfixes, features, refactors (strict TDD red-to-green). |
| **`Deep Investigation`** | Senior Dev, Tech Lead, QA + Researcher (Investigator) | Complex bugs needing deep codebase log/blame traces before planning. |
| **`External Dependency`** | Senior Dev, Tech Lead, QA + Researcher (Tech Evaluator) | New or upgraded external libraries requiring CVE/license audits. |
| **`Investigation Only`** | Researcher (or Tech Lead) | Pure root-cause analysis (`root_cause_r1.md`), zero code changes. |

## 3. Absorption Rules (Only Researcher Can Be Skipped)
Because `Senior Dev`, `Tech Lead`, and `QA` form the non-negotiable core, **neither Senior Dev nor QA can ever be skipped or absorb each other's duties**. Senior Dev NEVER writes tests, and QA NEVER writes production code.

| Skipped Agent | Covered By | Mandatory Invariant Rules | What the User Loses |
| :--- | :--- | :--- | :--- |
| **Researcher** | `Tech Lead` | Tech Lead writes codebase Root Cause Report (`root_cause_r1.md`). Strictly no web access. | Multi-round web surveys of external packages. |

## 4. Researcher Operational Modes (When Enabled)
When enabled, the Researcher operates in one of two modes:
1. **`Investigator` Mode (Bugfix, Internal Feature, Refactor):**
   - Codebase analysis only. **Zero web search**.
   - Tools: grep, LSP, `git log -S`, `git blame`, error log inspection.
   - Deliverable: `root_cause_r1.md` (root cause, blast radius, regression test criteria).
2. **`Tech Evaluator` Mode (New or Upgraded Dependency):**
   - Web search enabled, scoped to the approved library/topic.
   - Deliverable: `research_r<N>.md` with ROI table, $< 50$ LOC necessity check, license, and CVE audit.

## 5. Agent Selection via Explicit User Confirmation (No Keyword Guessing)
- **Zero Automatic Guessing:** The Manager MUST NOT attempt to deduce the preset or agents based on keyword regexes. Automatic keyword matching causes misclassifications.
- **Direct Consultation:** In Phase 2, the Manager confirms agent configuration with the user via `ask_question`. `Senior Dev`, `Tech Lead`, and `QA` are always active for code modifications; the only toggle is whether to include `Researcher`.
- The user selects the desired team configuration explicitly.

## 6. Interactive Selection Modal
Manager invokes `ask_question` with options:
1. "Standard Team (Senior Dev + Tech Lead + QA) [Recommended for code changes]"
2. "Full Team (Senior Dev + Tech Lead + QA + Researcher) [Recommended for complex investigations or new dependencies]"
3. "Investigation Only (Researcher/Lead analyzes root cause first; no code changes yet)"

## 7. Lifecycle Rules
- Selection is **locked** at `USER_PLAN_APPROVAL`. Later changes require explicit user re-approval.
- Adding Researcher mid-task is allowed (e.g., turning on Researcher after `DEP_REQUEST`). Log to `events.log`.
- Removing an agent after its first phase has started is strictly forbidden.
- Any attempt to disable Senior Dev, Tech Lead, or QA on a code modification task is rejected.
