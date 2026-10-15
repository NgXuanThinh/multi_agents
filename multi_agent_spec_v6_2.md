# Đặc Tả Kiến Trúc Hệ Thống Multi-Agent Kỹ Thuật Phần Mềm (v6.2)
*Kiến trúc Host-Native trên Antigravity, Tuyển chọn Agent động (Agent Selection & Absorption), Phân luồng Root Cause Investigator, Rào chắn Git cơ học & Chống ảo giác bằng Reference Check*

---

## 1. Nguyên Tắc Thiết Kế Cốt Lõi (v6.2)

1. **Manager là Agent điều phối chính (Host Session Agent):** Phiên làm việc chính của Antigravity đóng vai trò Manager. Manager trực tiếp quản lý máy trạng thái, phân rã task và kích hoạt các Subagents. Hoàn toàn không sử dụng MCP Server.
2. **Người dùng lựa chọn Subagents linh hoạt (Agent Selection & Presets):** Senior Dev và Tech Lead là bắt buộc. QA và Researcher là tùy chọn theo 4 Preset (`Quick`, `Bugfix`, `Feature`, `Dependency`).
3. **Cơ chế Hấp thụ vai trò (Absorption Rules):** Khi người dùng tắt QA, Senior Dev nhận nhiệm vụ viết test trong commit riêng trước khi sửa code, test bị đóng băng sau red-check. Khi tắt Researcher, Tech Lead lập báo cáo Root Cause Report trực tiếp từ codebase.
4. **Phân luồng Nghiên cứu chuyên biệt (Investigator vs Tech Evaluator):**
   - **Investigator (Bugfix, Refactor, Internal Feature):** Nghiên cứu nội bộ repo (grep, LSP, `git log -S`, `git blame`). Tắt hoàn toàn truy cập web.
   - **Tech Evaluator (Thêm/nâng cấp thư viện ngoài):** Mở truy cập web có phạm vi, bắt buộc thẩm định ROI Gate ($< 50$ dòng code tự viết).
5. **Rào chắn Git cơ học (Mechanical Diff Guard):** Mỗi lượt subagent sinh ra đúng một commit (`<role>:<state>:r<round>`). Bất kỳ vi phạm nào đều bị rollback tức thì bằng `git reset --hard HEAD~1`.
6. **Kiểm tra tham chiếu chống ảo giác (Reference Check):** Mọi file trong plan phải tồn tại trong `git ls-files`; mọi symbol phải tìm thấy qua `git grep -n`. Vi phạm bị đánh `BLOCKER` tự động.
7. **Bằng chứng bắt buộc cho Blocker (Anti-Sycophancy Evidence Rule):** Mọi `BLOCKER` của Tech Lead phải có bằng chứng cụ thể (`file:line`, CVE ID, hoặc reproduction test). Không có bằng chứng tự động hạ xuống `LOW_RISK`.
8. **Kiểm thử Red-to-Green tất định:** Test được phân loại rõ ràng: `characterization` (phải pass) và `new` (phải fail assertion). Đối với bugfix, test đầu tiên bắt buộc là regression test tái hiện đúng triệu chứng bug.
9. **Các trạng thái phụ có giới hạn cứng:** `FIX_LOOP` (max 3), `TEST_DISPUTE` (max 2), `AMEND_CONTRACT` (max 1), `ESCALATE_TO_USER`, `ABORTED`.
10. **Cổng duyệt người dùng hợp nhất (USER_PLAN_APPROVAL):** Người dùng duyệt cùng lúc Contract stubs + Dev Plan + QA Test Plan + Đóng băng tags trước khi viết bất kỳ dòng code thực thi nào.

---

## 2. Các Presets và Bảng Hấp Thụ (Absorption Matrix)

| Preset | Các Agent kích hoạt | Web Search | Mục đích sử dụng |
| :--- | :--- | :--- | :--- |
| **`Quick`** | Dev, Tech Lead | OFF | Chỉnh sửa nhỏ, rủi ro thấp trong 1 file |
| **`Bugfix`** | Dev, Tech Lead, QA | OFF | Tái hiện và sửa lỗi với Regression Test |
| **`Feature`** | Dev, Tech Lead, QA, Researcher (Investigator) | OFF | Tính năng nội bộ hoặc tái cấu trúc module |
| **`Dependency`** | Dev, Tech Lead, QA, Researcher (Tech Evaluator) | ON (Scoped) | Tích hợp thư viện mới hoặc nâng cấp package ngoài |

---

## 3. Máy Trạng Thái v6.2 (State Machine)

```text
INIT
  -> SELECT_AGENTS_AND_UAC   (User chọn preset/agents, chốt uac.md)
  -> ENV_PROFILE             (Manager thu thập facts, globs, baseline)
  -> RESEARCH_PHASE
       Investigator route:   INVESTIGATION (Cap 1) -> root_cause_r1.md
       Tech Evaluator route: RESEARCH_LOOP (Cap 3) -> research_r<N>.md -> USER_RESEARCH_APPROVAL
  -> DEP_SETUP               (Manager cài đặt & audit dependencies; tag deps-frozen)
  -> CONTRACT_PHASE          (Nếu interface_change: Dev stub skeleton; tag contract-frozen)
  -> PLANNING_LOOP           (Sequential: Dev plan -> QA plan -> Lead review -> Triage, Cap 3)
  -> USER_PLAN_APPROVAL      (Manager trình plan, critiques, contract; khóa cấu hình agents)
  -> TEST_AUTHORING          (QA viết tests, hoặc Dev nếu QA tắt)
  -> RED_CHECK               (Valid red assertion test, structured output)
  -> TEST_FREEZE             (git tag tests-frozen)
  -> IMPLEMENTATION          (Dev viết green code trong src_globs; mutation check)
  -> CODE_REVIEW             (Tech Lead diff review)
  -> LOCAL_TEST_GATE         (Manager chạy test_cmd & lint_cmd so với baseline)
  -> HUMAN_APPROVAL          (User duyệt diff, budget, hashes)
  -> DONE

Trạng thái phụ:
  FIX_LOOP          (Từ CODE_REVIEW, TEST_GATE hoặc HUMAN_APPROVAL; Cap 3)
  TEST_DISPUTE      (Khi Dev chứng minh test sai lệch so với UAC/contract; Cap 2)
  AMEND_CONTRACT    (Khi contract stubs cần điều chỉnh giữa chừng; Cap 1)
  ESCALATE_TO_USER  (Khi bất kỳ vòng lặp nào chạm trần mà vẫn còn blocker)
  ABORTED           (Thoát an toàn khi user hủy hoặc vi phạm bất biến)
```
