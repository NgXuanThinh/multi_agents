# Agent Selection, Presets & Absorption Rules (v6.2)

## 1. Agent Groups
| Group | Agent | Reason |
| :--- | :--- | :--- |
| **Required** | `Senior Dev` | Writes production code and implementation plans |
| **Required** | `Tech Lead` | Non-negotiable evidence gatekeeper: audits plans/diffs, anti-hallucination check |
| **Optional** | `QA` | Separation of duties between code author and test author |
| **Optional** | `Researcher` | External technology research or deep codebase investigation |
| **Always On** | `Manager` | Host session agent; controls state, gates, and diff guards |

## 2. Presets
| Preset | Active Agents | Web Search | Recommended Use |
| :--- | :--- | :--- | :--- |
| **`Quick`** | Dev, Tech Lead | OFF | Small, low-risk single-file edits |
| **`Bugfix`** | Dev, Tech Lead, QA | OFF | Fixing a defect with a regression test (Root Cause Report) |
| **`Feature`** | Dev, Tech Lead, QA, Researcher (Investigator) | OFF | Internal feature or architectural refactor |
| **`Dependency`** | Dev, Tech Lead, QA, Researcher (Tech Evaluator) | ON (Scoped) | New or upgraded package, external API integration |

## 3. Absorption Rules (Who Covers a Skipped Agent)
| Skipped Agent | Covered By | Mandatory Invariant Rules | What the User Loses (Shown at Selection) |
| :--- | :--- | :--- | :--- |
| **Researcher** | `Tech Lead` | Writes codebase Root Cause Report. No web access. New dependency requires `DEP_REQUEST`. | Independent multi-round technology exploration and deep package surveys. |
| **QA** | `Senior Dev` | Dev writes tests in a separate commit *before* any `src/` changes. Tests frozen after red-check. Tech Lead reviews tests for vacuity. | Separation of duties: Dev may write tests that conform to its own code assumptions. |
| **Both** | `Dev` + `Tech Lead` | Both sets of rules apply, plus a minimal UAC. | Both losses above. |

## 4. Researcher Operational Modes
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
- **Direct Consultation:** In Phase 2, the Manager presents the available presets to the user via `ask_question`, stating the trade-offs clearly:
  - `Quick`: Senior Dev + Tech Lead (Fastest, no QA separation)
  - `Bugfix`: Senior Dev + Tech Lead + QA (TDD red-to-green verification)
  - `Investigation / Why`: Researcher (or Tech Lead) (Produces root_cause_r1.md before any code is modified)
  - `Feature`: Senior Dev + Tech Lead + QA + Researcher (Investigator)
  - `Dependency`: Senior Dev + Tech Lead + QA + Researcher (Tech Evaluator)
- The user selects the desired team configuration explicitly.

## 6. Interactive Selection Modal
Manager invokes `ask_question` with options:
1. "Senior Dev + Tech Lead (Quick, small changes)"
2. "Senior Dev + Tech Lead + QA (Standard bugfix/feature with TDD)"
3. "Investigator only (Researcher/Lead analyzes root cause first, no code changes yet)"
4. "Full Team (Senior Dev + Tech Lead + QA + Researcher)"

## 7. Lifecycle Rules
- Selection is **locked** at `USER_PLAN_APPROVAL`. Later changes require explicit user re-approval.
- Adding an agent mid-task is allowed (e.g., turning on Researcher after `DEP_REQUEST`). Log to `events.log`.
- Removing an agent after its first phase has started is strictly forbidden.
- Invalid selections (disabling Senior Dev or Tech Lead in implementation tasks) are rejected by Manager.
