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

## 5. Selection Heuristics & Signals
The Manager selects the default preset using these signals:
- **`fix`, `bug`, `error`, `crash`, `leak`, `regression`:** $\to$ **`Bugfix`** preset (Researcher OFF).
- **Names library, SDK, API, or asks for integration:** $\to$ **`Dependency`** preset (Researcher ON - Tech Evaluator).
- **Touches shared modules or $> 3$ files:** $\to$ **`Feature`** preset (QA ON, Researcher ON - Investigator).
- **Single file, no public signature change:** $\to$ **`Quick`** preset allowed.
- **Security, auth, payments, migrations:** $\to$ QA ON and Tech Lead review depth raised.

## 6. Interactive Selection Prompt
Before Phase 1 finishes, Manager prompts user via `ask_question`:
1. Guess of `task_type` with one-line rationale.
2. Required agents (locked): `Senior Dev`, `Tech Lead`.
3. Recommended preset and toggles for `QA` and `Researcher`.
4. "What you lose" notice for any OFF agent.
5. If user chooses "default", proceed with recommendation.

## 7. Lifecycle Rules
- Selection is **locked** at `USER_PLAN_APPROVAL`. Later changes require explicit user re-approval.
- Adding an agent mid-task is allowed (e.g., turning on Researcher after `DEP_REQUEST`). Log to `events.log`.
- Removing an agent after its first phase has started is strictly forbidden.
- Invalid selections (disabling Senior Dev or Tech Lead) are rejected by Manager.
