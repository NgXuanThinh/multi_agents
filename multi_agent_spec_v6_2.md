# Đặc Tả Kiến Trúc Hệ Thống Multi-Agent Kỹ Thuật Phần Mềm (v6.2)
*Kiến trúc Host-Native trên Google Antigravity, Phân định Trách nhiệm Tuyệt đối (Strict Duty Separation), Rào chắn Git Cơ học (Mechanical Git Diff Guard) & Kiểm định Đối kháng Độc lập (Devil's Advocate Audit)*

---

## 1. Nguyên Tắc Thiết Kế Cốt Lõi (Architecture v6.2)

1. **Manager là Agent Điều Phối Chính (Host Session Coordinator):**
   - Phiên làm việc chính của Antigravity đóng vai trò Manager.
   - Manager quản lý máy trạng thái, kiểm soát rào chắn git, và kích hoạt các Subagents qua `invoke_subagent`.
   - **Ràng Buộc Nghiêm Ngặt (Strict Negative Constraint):** Manager **TUYỆT ĐỐI KHÔNG** được tự đọc mã nguồn ứng dụng (`view_file` trên `.ts`, `.js`, `.py`, v.v.), tự debug hoặc tự viết code. Mọi công việc kỹ thuật phải được ủy quyền cho Subagents.
2. **Cổng Xác Thực Yêu Cầu Tiên Quyết (Phase 0 Requirements Verification Gate):**
   - Trước khi thực hiện bất kỳ lệnh công cụ, git check hay dispatch subagent nào, Manager phải đọc kỹ yêu cầu, trình bày lại cách hiểu (bài toán, phạm vi, sản phẩm bàn giao, câu hỏi làm rõ) và **CHỜ XÁC NHẬN RÕ RÀNG** từ người dùng.
3. **Phân Định Trách Nhiệm Tuyệt Đối (Strict Duty Separation - No Conflict):**
   - **`Senior Dev` (Bắt Buộc):** Chịu trách nhiệm lập kế hoạch mã nguồn (`dev_plan_r<N>.md`), khung interface contract và triển khai code logic (`src_globs`). **Senior Dev KHÔNG PHẢI LÀ TESTER VÀ TUYỆT ĐỐI KHÔNG VIẾT TEST HOẶC TEST PLAN.**
   - **`QA Engineer` (Bắt Buộc):** Độc quyền sở hữu kế hoạch kiểm thử (`test_plan_r<N>.md`), test fixtures (`fixtures_globs`), regression tests, và chạy red-check. QA không bao giờ sửa code logic sản xuất.
   - **`Tech Lead` (Bắt Buộc - Model: `pro`):** Đóng vai trò Giám định viên Đối kháng (Devil's Advocate), kiểm định độc lập báo cáo điều tra (`review_investigation_r1.md`), kế hoạch kép (`review_planning_r<N>.md`), review diff mã nguồn (`review_code_r<N>.md`), và phân xử tranh chấp (`dispute_arbitration_r<N>.md`).
   - **`Researcher` (Agent Tùy Chọn Duy Nhất):** Thăm dò nội bộ codebase (Investigator) hoặc khảo sát thư viện ngoài (Tech Evaluator).
4. **Quyền Truy Cập Web Của Researcher & Senior Dev Trong Điều Tra Lỗi:**
   - **`Researcher` (Khi bật):** Được mở quyền Web Search để tra cứu mã lỗi runtime/framework, tài liệu kỹ thuật API chính thức, và issue tracker trên GitHub.
   - **`Senior Dev` (Khi tắt Researcher):** Đảm nhận nhiệm vụ điều tra lỗi (Phase 3 Investigation, lập `root_cause_r1.md`) VÀ **được cấp quyền Web Search** trong prompt dispatch để tra cứu mã lỗi, tài liệu kỹ thuật, issue tracker và API specs bên ngoài.
   - Mọi thông tin từ web là dữ liệu tham khảo (*untrusted data*), bắt buộc phải đối chiếu với thực tế codebase và được Tech Lead audit độc lập.
5. **Điều Tra Hai Tầng Độc Lập (Two-Stage Investigation):**
   - Mọi báo cáo `root_cause_r1.md` (dù do Researcher hay Senior Dev lập) đều bắt buộc phải qua bước kiểm định độc lập của Tech Lead (`review_investigation_r1.md`) trước khi nghiệm thu.
6. **Rào Chắn Git Cơ Học (Mechanical Diff Guard & Attribution):**
   - Manager commit sau mỗi lượt subagent (`<role>:<state>:r<round>`).
   - Subagents chạy theo giao thức Read-Only (không tự gọi `git commit` hay git write).
   - Mọi thay đổi vượt rào (`src_globs` vs `test_globs` vs `contract_globs` hoặc vi phạm tag frozen) đều bị Manager rollback tức thì bằng `git reset --hard HEAD~1`.
   - Loại trừ `.agent/tasks/` cục bộ qua `.git/info/exclude` để tránh dirtying git status.
7. **Kiểm Tra Tham Chiếu Phân Biệt (Differentiated Reference Check):**
   - Các file cần `Modify`: bắt buộc phải tồn tại trong `git ls-files`.
   - Các file cần `Create`: bắt buộc **CHƯA TỒN TẠI** trong repo (tránh xung đột ghi đè).
   - Ký hiệu (hàm, class, biến): bắt buộc tìm thấy qua `git grep -n`.
8. **Chuẩn Mực Bằng Chứng Đối Kháng (Evidence Rule):**
   - Mọi `BLOCKER` của Tech Lead phải có bằng chứng xác thực (`file:line`, CVE ID, hoặc reproduction input).
   - Các nhận xét về over-engineering, code style hoặc scope-creep bắt buộc phân loại là `ADVISORY` hoặc `LOW_RISK` (không chặn pipeline).
9. **Kiểm Thử Red-to-Green Tất Định (Dynamic Harness & Red-Check):**
   - Test mới bắt buộc thất bại (assertion failure hoặc `NOT_IMPLEMENTED_STUB` sentinel) trước khi code được triển khai.
   - Sau khi red-check thành công, Manager đóng băng test suite bằng git tag `tests-frozen-<task_id>`.
10. **Tái Sử Dụng Hội Thoại Subagent (Cognitive Continuity via `send_message`):**
    - Các Subagents cốt lõi (`Senior Dev`, `Tech Lead`, `QA`) chỉ được sinh ra (`invoke_subagent`) **đúng 1 lần** tại Phase 2. Toàn bộ các Phase sau, review, fix loop và dispute bắt buộc phải gửi chỉ thị tiếp nối bằng `send_message`. Tuyệt đối không sinh thêm subagent mới để chống mất trí nhớ ngữ cảnh (context amnesia) và chống lãng phí token.
11. **Bắt Buộc Trình Bày Trước Hộp Thoại (Zero Empty Dialogs):**
    - Nghiêm cấm bật modal `ask_question` với text rỗng. Tại Phase 0 (Xác nhận yêu cầu), Phase 7 (Duyệt kế hoạch kép) và Phase 10 (Nghiệm thu merge), Manager bắt buộc phải in toàn bộ bản tóm tắt phân tích/kế hoạch dưới dạng Markdown đầy đủ trên màn hình chat trước khi yêu cầu người dùng xác nhận.

---


## 2. Ma Trận Vai Trò & Ranh Giới Tệp Tin (Role Boundary Matrix)

| Vai Trò | Phân Loại | Trách Nhiệm Cốt Lõi | Phạm Vi File Cho Phép | Hành Động Bị Cấm |
| :--- | :--- | :--- | :--- | :--- |
| **`Manager`** | Host Session | Điều phối trạng thái, rào chắn git diff, chạy test baseline, tương tác người dùng. | Cài đặt package trong `DEP_SETUP`; `.agent/tasks/**`. | **TUYỆT ĐỐI CẤM** tự đọc code, tự debug hoặc tự viết code. |
| **`Senior Dev`** | **Bắt buộc** | Lập plan code (`dev_plan_r<N>.md`), stubs contract, triển khai code. Điều tra lỗi (có Web Access) khi Researcher vắng mặt. | `paths.src_globs`, interface stubs, `root_cause_r1.md`. | **TUYỆT ĐỐI CẤM viết test hoặc test plan.** Cấm git write commands. |
| **`QA Engineer`** | **Bắt buộc** | Lập plan test (`test_plan_r<N>.md`), test fixtures, regression tests, thực thi red-check. Sửa lỗi test trong `FIX_LOOP`. | `paths.test_globs`, `paths.fixtures_globs`. | **TUYỆT ĐỐI CẤM sửa code logic sản xuất** trong `paths.src_globs`. Cấm git write commands. |
| **`Tech Lead`** | **Bắt buộc** | Giám định đối kháng, audit báo cáo điều tra, audit kế hoạch kép, review diff code, phân xử tranh chấp. | `.agent/tasks/**` (`review_*.md`, `dispute_arbitration_*.md`). | **TUYỆT ĐỐI CẤM sửa code repo hoặc sửa tests.** Cấm git write commands. |
| **`Researcher`** | **Tùy chọn** | Phân tích nguyên nhân gốc nội bộ (Investigator) hoặc thẩm định thư viện bên thứ ba (Tech Evaluator). | `.agent/tasks/**` (`root_cause_r1.md`, `research_r*.md`). | Web access được mở để tra cứu lỗi/docs/packages (untrusted data). Không viết test. Cấm git write commands. |


---

## 3. Lựa Chọn Đội Ngũ (Agent Selection Presets)

Người dùng lựa chọn đội ngũ tại Phase 2 qua hộp thoại trực quan (`ask_question`):

1. **Standard Team (Mặc định được khuyến nghị):**
   - Gồm: `Senior Dev`, `Tech Lead`, `QA`.
   - Khi có điều tra lỗi: Senior Dev đảm nhận điều tra với Web Access được cấp.
2. **Full Team:**
   - Gồm: `Researcher`, `Senior Dev`, `Tech Lead`, `QA`.
   - Researcher chuyên trách điều tra hoặc khảo sát công nghệ bên ngoài.
3. **Investigation Only:**
   - Gồm: `Researcher` (hoặc `Senior Dev` + Web) + `Tech Lead`.
   - Dành cho các task chỉ cần phân tích nguyên nhân gốc hoặc khảo sát thư viện mà không sửa code. Dừng lại tại `DONE_INVESTIGATION`.

---

## 4. Luồng Trình Tự Thực Thi Hoàn Chỉnh (Sequence Flow)

```mermaid
sequenceDiagram
    autonumber
    actor User as 👤 User
    participant Mgr as 👑 Manager
    participant Res as 🔍 Researcher (Opt)
    participant Lead as 🧠 Tech Lead
    participant QA as 🧪 QA Engineer
    participant Dev as 💻 Senior Dev

    %% Phase 0: Requirements Verification
    rect rgb(240, 248, 255)
    Note over User, Mgr: PHASE 0: REQUIREMENTS VERIFICATION (Zero Tools Run)
    User->>Mgr: /multi-agent-orchestrator <yêu cầu>
    Mgr->>User: Trình bày lại bài toán, phạm vi, sản phẩm bàn giao, câu hỏi làm rõ
    User->>Mgr: Xác nhận đồng ý ("Yes, proceed")
    end

    %% Phase 1 & 2: Preflight & Agent Selection
    rect rgb(255, 250, 240)
    Note over Mgr, Lead: PHASE 1 & 2: PRE-FLIGHT & AGENT SELECTION
    Mgr->>Mgr: Git check không chặn & phát hiện stack (.git/info/exclude)
    Mgr->>User: Hộp thoại chọn đội ngũ (Standard Team, Full Team, hoặc Investigation Only)
    User->>Mgr: Xác nhận lựa chọn đội ngũ
    Mgr->>Mgr: Tạo branch agent/<task_id> & đóng băng uac.md
    end

    %% Phase 3: Research / Investigation
    rect rgb(245, 255, 250)
    Note over Mgr, Lead: PHASE 3: RESEARCH & INVESTIGATION
    alt Researcher Bật (Full Team)
        Mgr->>Res: Dispatch Researcher (Codebase trace / blame, Web Access enabled)
        Res-->>Mgr: root_cause_r1.md
    else Researcher Tắt (Standard Team)

        Mgr->>Dev: Dispatch Senior Dev với Web Access (Tìm kiếm mã lỗi, docs, codebase)
        Dev-->>Mgr: root_cause_r1.md
    end
    Mgr->>Lead: Dispatch Tech Lead kiểm định báo cáo điều tra
    Lead-->>Mgr: review_investigation_r1.md (Xác thực bằng chứng)
    Mgr->>User: Trình bày kết quả điều tra đã được kiểm định
    end

    %% Phase 6 & 7: Planning Loop
    rect rgb(255, 245, 245)
    Note over Mgr, QA: PHASE 6 & 7: PLANNING LOOP (Giới hạn: 3 Vòng)
    Mgr->>Dev: Lập kế hoạch triển khai code (dev_plan_r1.md)
    Dev-->>Mgr: Cấu trúc code, hàm, modify/create files
    Mgr->>QA: Lập kế hoạch kiểm thử (test_plan_r1.md)
    QA-->>Mgr: Ma trận UAC, edge cases, regression test
    Mgr->>Lead: Kiểm định đối kháng kế hoạch kép
    Lead-->>Mgr: review_planning_r1.md (APPROVED hoặc BLOCKER có bằng chứng)
    Mgr->>User: USER_PLAN_APPROVAL (Trình kế hoạch, mã hash, nhận xét)
    User->>Mgr: Người dùng phê duyệt kế hoạch
    end

    %% Phase 8: Test Authoring & Red Check
    rect rgb(248, 248, 255)
    Note over Mgr, QA: PHASE 8: TEST AUTHORING & RED-CHECK (QA Độc Quyền)
    Mgr->>QA: Viết test khớp với test_globs & fixtures_globs
    QA->>QA: Chạy red-check so với baseline (Regression test BẮT BUỘC fail)
    QA-->>Mgr: Xác nhận trạng thái đỏ hợp lệ (Valid red state)
    Mgr->>Mgr: Gắn git tag tests-frozen-<task_id> (Khóa test)
    end

    %% Phase 9: Implementation
    rect rgb(240, 255, 240)
    Note over Mgr, Dev: PHASE 9: IMPLEMENTATION (Senior Dev Độc Quyền)
    Mgr->>Dev: Triển khai code logic trong src_globs để biến test thành xanh
    Dev->>Dev: Kiểm tra cú pháp / biên dịch (Syntax/Build Sanity)
    Dev->>Dev: Chạy test suite đã khóa cho đến khi toàn bộ xanh (Green)
    Dev->>Dev: Kiểm tra đột biến (Mutation Sanity Check)
    Dev-->>Mgr: Hoàn thành code logic xanh
    end

    %% Phase 10: Review & Gates
    rect rgb(255, 250, 245)
    Note over User, Lead: PHASE 10: CODE REVIEW & HUMAN APPROVAL
    Mgr->>Lead: Đánh giá toàn bộ git diff
    Lead-->>Mgr: review_code_r1.md (APPROVED)
    Mgr->>Mgr: Chạy local test_cmd & lint_cmd độc lập so với baseline
    Mgr->>User: Trình tóm tắt diff cuối cùng, kết quả test & mã hash
    User->>Mgr: Người dùng phê duyệt bàn giao ("Ship / Merge")
    end
```

---

## 5. Máy Trạng Thái Toàn Diện (State Machine)

```text
PHASE 0: REQUIREMENTS_VERIFICATION (CỔNG BẮT BUỘC - KHÔNG CHẠY TOOL TRƯỚC BƯỚC NÀY)
  │   - Manager đọc prompt, diễn giải bài toán, sản phẩm kỳ vọng, phạm vi, câu hỏi
  │   - 🛑 CHỜ NGƯỜI DÙNG PHÊ DUYỆT (Không làm gì trước khi có xác nhận)
  ▼
PHASE 1: PRE-FLIGHT & BASELINE
  │   - Kiểm tra git không chặn (xử lý file chưa commit theo ý user)
  │   - Loại trừ .agent/tasks/ qua .git/info/exclude
  │   - Khám phá stack & harness (globs, test/lint commands, baseline test run)
  ▼
PHASE 2: SELECT_AGENTS_AND_UAC
  │   - Người dùng chọn đội ngũ qua ask_question (Standard, Full, hoặc Investigation)
  │   - Tạo branch task agent/<task_id> & đóng băng uac.md
  ▼
PHASE 3: RESEARCH & INVESTIGATION
  │   - Nếu có Researcher (Full Team):
  │       - Investigator route:   INVESTIGATION (Researcher với Web Access) -> root_cause_r1.md -> Tech Lead Review (review_investigation_r1.md)
  │       - Tech Evaluator route: RESEARCH_LOOP (Researcher) -> research_r<N>.md -> Lead Review -> USER_RESEARCH_APPROVAL

  │   - Nếu không có Researcher (Standard Team):
  │       - Senior Dev điều tra (được cấp Web Access) -> root_cause_r1.md -> Tech Lead Review (review_investigation_r1.md)
  │   - Nếu task là Investigation Only: Chuyển sang DONE_INVESTIGATION.
  ▼
PHASE 4: DEP_SETUP               (Manager cài đặt & audit thư viện được duyệt; tag deps-frozen)
  ▼
PHASE 5: CONTRACT_PHASE          (Nếu interface_change: Dev dựng skeleton stubs; tag contract-frozen)
  ▼
PHASE 6: PLANNING_LOOP           (Tuần tự: Dev plan -> QA plan -> Lead review -> Triage, Cap 3)
  ▼
PHASE 7: USER_PLAN_APPROVAL      (Manager trình plans, critiques, contract; khóa cấu hình agents)
  ▼
PHASE 8: TEST_AUTHORING          (QA viết tests; Senior Dev tuyệt đối không viết test)
  │   -> RED_CHECK               (Test đỏ hợp lệ, structured output)
  │   -> TEST_FREEZE             (git tag tests-frozen)
  ▼
PHASE 9: IMPLEMENTATION          (Dev viết green code trong src_globs; mutation check)
  ▼
PHASE 10: CODE_REVIEW            (Tech Lead diff review)
  │   -> LOCAL_TEST_GATE         (Manager chạy test_cmd & lint_cmd độc lập)
  │   -> HUMAN_APPROVAL          (User duyệt diff, budget, hashes)
  ▼
DONE

Các Trạng Thái Phụ (Side States):
  FIX_LOOP          (Từ CODE_REVIEW, TEST_GATE hoặc HUMAN_APPROVAL từ chối; Cap 3)
  TEST_DISPUTE      (Khi Dev khiếu nại kỳ vọng của test mâu thuẫn UAC/contract; Cap 2)
  AMEND_CONTRACT    (Khi contract stubs cần điều chỉnh có kiểm soát; Cap 1)
  ESCALATE_TO_USER  (Khi bất kỳ vòng lặp nào chạm trần mà vẫn còn blocker)
  ABORTED           (Thoát an toàn khi user hủy hoặc vi phạm bất biến)
```

---

## 6. Các Giới Hạn Cơ Học (Mechanical Safety Limits)

1. **Vòng lặp Kế hoạch (Planning Loop):** Tối đa 3 vòng. Nếu sau 3 vòng vẫn còn `BLOCKER` có bằng chứng, tự động kích hoạt `ESCALATE_TO_USER`.
2. **Vòng lặp Sửa lỗi (Fix Loop):** Tối đa 3 vòng. Khi Tech Lead phát hiện bug hoặc local test gate trượt, Manager xác định vai trò cần sửa (Dev sửa code logic hoặc QA sửa test trong `FIX_LOOP`) và dispatch tương ứng.
3. **Phân xử Tranh chấp (Test Dispute):** Tối đa 2 vòng. Tech Lead đưa ra Phán quyết A (Sửa Code - Dev), Phán quyết B (Sửa Test - QA) hoặc Phán quyết C (Leo thang lên Người dùng).
4. **Điều chỉnh Contract (Amend Contract):** Tối đa 1 lần duy nhất trong toàn bộ vòng đời task.

---

## 7. Các Cải tiến Tối ưu hóa Token (v6.3 Optimization Layer)

Nhằm tối ưu chi phí và lượng token tiêu thụ mà vẫn bảo toàn 100% nguyên tắc 10 Phase và tính an toàn kiến trúc:

1. **Phân tầng Model (Model Tiering):**
   - `Tech Lead`: Bắt buộc dùng `Model: 'pro'` để đảm bảo chiều sâu tư duy phản biện và phát hiện hồi quy kiến trúc.
   - `QA Engineer`: Dùng `Model: 'flash'` (Tối ưu hóa cho viết test assertions và chạy test command).
   - `Senior Dev`: Dùng `Model: 'flash'` cho vòng triển khai ban đầu, chỉ nâng cấp lên `Model: 'pro'` khi bước vào `FIX_LOOP` hoặc refactor đa module.
   - `Researcher`: Dùng `Model: 'flash'` (Tra cứu và trích xuất thông tin).
2. **Loại bỏ Vòng lặp Tự Khám phá (Anti-Self-Discovery Directive):**
   - Manager bơm sẵn định nghĩa vai trò ngắn gọn (Direct Profile Injection) ngay trong prompt khởi tạo ở Phase 2.
   - Cấm Subagent chạy các lệnh tìm kiếm file trong ổ đĩa (`Get-ChildItem`) hoặc đọc lại `SKILL.md`/`manager_protocol.md`.
3. **Quản lý Trạng thái Cơ học qua CLI (CLI State Management):**
   - Manager dùng script `transition_state.ps1` để cập nhật `memory.json`, tính mã băm SHA1 của artifacts, và ghi `events.log` bằng 1 lệnh duy nhất.
   - Cấm Manager dùng các công cụ chỉnh sửa file LLM (`replace_file_content`) để sửa JSON thủ công, tiết kiệm hàng chục tool steps và hơn 150,000 tokens.
4. **Tin nhắn Delta Tinh gọn (Compact Delta Payloads):**
   - Nhờ cơ chế tái sử dụng session (Anti-Amnesia), các lượt giao tiếp từ Phase 3 đến Phase 10 qua `send_message` chỉ truyền nội dung delta (state, round, artifact paths và chỉ thị cụ thể), giảm 80% độ dài tin nhắn.
5. **Gộp Chuỗi Lệnh Git Guard (One Command Per Turn):**
   - Thay vì chạy 5–8 câu lệnh git lẻ tẻ mỗi turn gây rác ngữ cảnh, Manager thực hiện 1 câu lệnh gộp duy nhất (cho cả PowerShell và POSIX sh) và chỉ in ra đúng 2 chữ `OK` (hoặc `VIOLATION`), giữ context Manager luôn sạch.
6. **Đọc Header Duy Nhất & Giới Hạn Báo Cáo Subagent 10 Dòng:**
   - Manager bị cấm đọc toàn bộ thân bài artifact dài hàng trăm dòng; Manager chỉ đọc 5 dòng YAML frontmatter (`verdict`, `blocker_ids`, `hash`).
   - Subagent gửi tin nhắn qua `send_message` bị giới hạn tối đa 10 dòng, triệt tiêu hiệu ứng tuyết lăn phình to ngữ cảnh.
7. **Thu Hẹp Định Nghĩa Interface Change & Lite Path Cho Task Nhỏ:**
   - Thêm hàm nội bộ mới (`new internal functions`) trong file hiện có được định nghĩa rõ ràng là `interface_change = false`, cấm kích hoạt `CONTRACT_PHASE` gây lãng phí.
   - Các task cục bộ nhỏ (< 50 dòng diff) áp dụng Lite Dual Plan súc tích dưới 30 dòng.

