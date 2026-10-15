# Memory Schema & Lifecycle Invariants (v6.2)

## 1. Schema Definition (`.agent/tasks/<task_id>/memory.json`)
The Manager maintains `memory.json` directly using standard file editing tools:

```json
{
  "task_id": "TASK-202610151030",
  "base_commit": "e5f2a1b",
  "branch": "agent/TASK-202610151030",
  "task_type": "bugfix",
  "current_state": "SELECT_AGENTS_AND_UAC",
  "execution_preset": "bugfix",
  "agents": {
    "required": ["senior_dev", "tech_lead"],
    "enabled_optional": ["qa"],
    "disabled_optional": ["researcher"],
    "selection_locked": false
  },
  "research_mode": "investigator",
  "needs_external_dependency": false,
  "interface_change": null,
  "paths": {
    "src_globs": ["src/**", "!**/*.test.*"],
    "test_globs": ["tests/**", "**/*.test.*"],
    "shared_config_globs": [],
    "manifest_files": ["package.json"]
  },
  "commands": {
    "test_cmd": "npm test",
    "lint_cmd": "npm run lint"
  },
  "baseline": {
    "tests_passing": true,
    "known_failures": []
  },
  "loops": {
    "investigation":   { "round": 0, "cap": 1 },
    "research":        { "round": 0, "cap": 3 },
    "planning":        { "round": 0, "cap": 3 },
    "fix":             { "round": 0, "cap": 3 },
    "test_dispute":    { "round": 0, "cap": 2 },
    "amend_contract":  { "round": 0, "cap": 1 }
  },
  "artifacts": {
    "uac": { "path": "uac.md", "hash": "a1b2c3d4..." }
  },
  "tags": [],
  "files_read": [],
  "open_blockers": [],
  "budget": {
    "max_subagent_calls": 30,
    "calls_used": 0,
    "est_tokens_used": 0,
    "started_at": "2026-10-15T15:00:00Z",
    "wall_clock_limit_min": 120
  }
}
```

## 2. Update Invariants
1. **Loop Counters:**
   - Changing `current_state` NEVER resets any loop counter.
   - A loop counter resets to `0` ONLY when that loop is entered from outside it, never on re-entry from its own revision cycle.
   - A loop counter increments exactly once per Tech Lead review of that loop.
2. **Artifact Integrity:**
   - Every artifact written updates `artifacts` with its `git hash-object` value.
   - Any mismatch between an on-disk artifact hash and `memory.json` marks the artifact as tampered or stale.
3. **Event Logging:**
   - Every state transition appends one line to `.agent/tasks/<task_id>/events.log` (`<timestamp> | <from_state> -> <to_state> | <reason>`).
4. **Grounding Trace:**
   - `files_read` records every file path any subagent reports reading.
