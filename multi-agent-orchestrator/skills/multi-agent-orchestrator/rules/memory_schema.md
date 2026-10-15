# Memory Schema & Lifecycle Invariants

## 1. Schema Definition (`.agent/tasks/<task_id>/memory.json`)
The Manager maintains `memory.json` directly using standard file editing tools:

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
  "uac_hash": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
  "open_blockers": [
    {
      "issue_id": "SEC-01",
      "severity": "BLOCKER",
      "evidence": "CVE-2024-12345 in dependency xyz",
      "description": "Package has unpatched remote code execution vulnerability"
    }
  ],
  "token_budget": {
    "max_allowed": 150000,
    "consumed_total": 0,
    "breakdown_by_role": {
      "manager": 0,
      "researcher": 0,
      "tech_lead": 0,
      "senior_dev": 0,
      "qa": 0
    }
  }
}
```

## 2. Update Invariants
1. **Loop Counters:**
   - Loop counters (`loops.research.round`, `loops.planning.round`, `loops.code_fix.round`) are initialized to `1` when the loop is first entered.
   - Loop counters increment ONLY when the Manager triages review findings, finds active `BLOCKER`s, and commands a revision.
   - Internal sub-phase transitions (e.g., `DEV_PLAN_DRAFT` $\to$ `TESTER_PLAN_DRAFT`) DO NOT reset loop counters.
2. **Phase Tracking:**
   - `current_phase` reflects the current major state (e.g. `RESEARCH_LOOP`, `CONTRACT_SKELETON`, `PLANNING_LOOP`, `EXECUTION`, `CODE_REVIEW`, `LOCAL_TEST_GATE`, `HUMAN_APPROVAL`).
3. **Blocker Management:**
   - Blockers require valid evidence per `evidence_rule.md`.
   - When resolved by subagent revisions, Manager clears them from `open_blockers`.
4. **Token Accounting:**
   - Manager updates `consumed_total` and `breakdown_by_role` at the end of each subagent invocation.
