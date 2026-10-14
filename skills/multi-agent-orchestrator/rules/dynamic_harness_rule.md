# Dynamic Polyglot Harness & Red-Check Rules

## 1. Stack Auto-Detection
The project ecosystem is detected at Phase 0 and determines how tests and harnesses are generated:
- **Node.js / TypeScript (`package.json`, `tsconfig.json`):**
  - Runner: `npm test` or `npx jest --json` / `vitest --reporter=json`.
  - Extension: `.test.ts`, `.test.js`, or `__tests__/*.js`.
- **Python (`pyproject.toml`, `requirements.txt`):**
  - Runner: `pytest --junitxml=report.xml` or `python -m unittest`.
  - Extension: `test_*.py`.
- **Go (`go.mod`):**
  - Runner: `go test -json ./...`.
  - Extension: `*_test.go`.
- **Rust (`Cargo.toml`):**
  - Runner: `cargo test -- --format json`.
  - Extension: `tests/*.rs` or `#[cfg(test)]`.

## 2. Test Classification (Characterization vs New)
QA must classify tests explicitly in `test_plan_r<N>.md`:
1. **`characterization` tests:**
   - Designed to verify legacy, untouched paths.
   - **MUST PASS** on baseline skeleton stubs (exit code `0`).
2. **`new` tests:**
   - Designed to verify new requirements and features.
   - **MUST FAIL** on baseline skeleton stubs specifically due to an assertion failure.

## 3. Red-Check Validation Invariants
The red-check runner script is generated in `.agent/tasks/<task_id>/generated_harness/run_red_check.<ext>`:
- **Valid Red State (ACCEPTED):**
  - New test runner exits with non-zero due to an assertion failure (`assert`, `expect().toBe()`, `NotImplementedError`, `panic: assert`).
  - Characterization tests pass with code 0.
- **Invalid Red State (REJECTED):**
  - Fails due to syntax error, compilation error, or missing module import.
  - New test passes with code 0 (vacuous test).

## 4. Mutation Sanity Check
After Senior Dev implements functional code and all tests turn green:
1. Dev intentionally flips a conditional logic check in `src/` (e.g. `>` to `<=`, or `true` to `false`).
2. Dev runs tests: at least ONE test MUST FAIL.
3. Dev reverts the mutation before staging and committing.
