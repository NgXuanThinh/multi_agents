# Test-vs-Code Dispute Protocol

## 1. Context & Purpose
Because Senior Dev cannot modify tests and QA cannot modify source code, an erroneous expectation or invalid mock written by QA could cause a deadlock where Dev can never achieve green.

## 2. Triggering a Dispute
If Senior Dev demonstrates that a test cannot pass due to an error in the test itself:
1. Dev logs a dispute in `.agent/tasks/<task_id>/disputes.md`:
   ```markdown
   ## Dispute DISP-01
   - **Test File:** `tests/auth.test.ts:42`
   - **Contract Reference:** `contracts/auth.ts:15`
   - **Dev Argument:** Test expects `status: 400` when input is valid, contradicting the contract specification that returns `status: 200`.
   - **Evidence:** Concrete diff between contract definition and test assertion.
   ```

## 3. Tech Lead Arbitration
1. Manager invokes `Tech Lead` to arbitrate the dispute.
2. Tech Lead evaluates `uac.md` and `contracts/`:
   - **Verdict A (Test Flawed):** QA is invoked to update the test file. The test suite is re-verified via red-check and re-tagged `tests-frozen`.
   - **Verdict B (Implementation Flawed):** Dev is commanded to fix the production code.
