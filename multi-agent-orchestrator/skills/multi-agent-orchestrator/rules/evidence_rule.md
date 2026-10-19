# Evidence Rule for Tech Lead Critiques (Anti-Sycophancy)

## 1. Objective
Prevent false-positive blocker spam and infinite review loops caused by model hallucination, speculative devil's advocacy, or subjective opinions.

## 2. Mandatory Evidence Standard for `BLOCKER`
Every issue tagged as `BLOCKER` by the Tech Lead MUST cite concrete, verifiable evidence:
1. **Code Defect:** Specific `file_path:line_number`, input value, and deterministic reproduction scenario (e.g. unhandled null pointer or race condition).
2. **Security / Vulnerability:** Concrete CVE identifier with official advisory URL, or demonstration of unsafe code execution (`eval`, SQL injection).
3. **Contract Violation:** Exact signature diff proving incompatibility with `paths.contract_globs`.
4. **Vacuous Test:** Demonstration that a test asserts nothing, mocks away core logic, or passes unconditionally.
5. **Direct UAC Violation:** Concrete requirement in `uac.md` that is explicitly contradicted by the plan.
6. **Reference Defect:** Concrete CLI output from `git ls-files --error-unmatch` or `git grep -n` demonstrating that a file or symbol planned for `Modify` does not exist, or a planned `Create` collides with an existing file.

## 3. Scope-Creep & Over-Engineering Classification
- Subjective opinions regarding "over-engineering", aesthetic design choices, or general complexity concerns MUST be categorized as `ADVISORY` or `LOW_RISK`.
- They are recorded in the task notes and presented to the user at `USER_PLAN_APPROVAL` as human decision points. They **NEVER block the planning loop** or increment loop blocker counters.

## 4. Automatic Downgrade Protocol
When the Manager triages findings from `review_planning_r<N>.md` or `review_investigation_r<N>.md`:
- If an issue is labeled `BLOCKER` but lacks concrete file/line/CVE/reproduction/CLI evidence, the Manager MUST automatically downgrade it to `LOW_RISK`.
- If zero valid `BLOCKER`s remain after triage, the review is declared passed and the loop exits cleanly.
- If verified `BLOCKER`s remain, the loop counter increments by 1 and the plan routes back for revision.
