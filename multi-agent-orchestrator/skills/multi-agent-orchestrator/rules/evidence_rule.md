# Evidence Rule for Tech Lead Critiques (Anti-Sycophancy)

## 1. Objective
Prevent false-positive blocker spam and infinite review loops caused by model hallucination or overzealous devil's advocacy.

## 2. Mandatory Evidence Standard for `BLOCKER`
Every issue tagged as `BLOCKER` by the Tech Lead MUST cite concrete, verifiable evidence:
1. **Code Defect:** Specific `file_path:line_number`, input value, and deterministic reproduction scenario (e.g. unhandled null pointer or race condition).
2. **Security / Vulnerability:** Concrete CVE identifier with official advisory URL, or demonstration of unsafe code execution (`eval`, SQL injection).
3. **Contract Violation:** Exact signature diff proving incompatibility with `contracts/`.
4. **Vacuous Test:** Demonstration that the test asserts nothing or passes unconditionally.
5. **Direct UAC Violation:** Concrete requirement in `uac.md` that is explicitly contradicted by the plan.

## 3. Automatic Downgrade Protocol
When the Manager triages findings from `review_r<N>.md`:
- If an issue is labeled `BLOCKER` but lacks concrete file/line/CVE/reproduction evidence, the Manager MUST automatically downgrade it to `LOW_RISK`.
- Downgraded issues are recorded in the risk log, but DO NOT increment loop counters or block the transition to the next phase.
