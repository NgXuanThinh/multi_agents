# Đặc Tả Kiến Trúc Hệ Thống Multi-Agent Kỹ Thuật Phần Mềm (v6.1)
*Kiến trúc Host-Native trên Antigravity, điều phối bằng Agent-Manager, loại bỏ MCP Server, tối ưu Token & Vòng lặp phản biện khắt khe*

---

## 1. Nguyên Tắc Thiết Kế Cốt Lõi

1. **Manager là Agent điều phối chính (Host Session Agent):** Phiên làm việc chính của Antigravity đóng vai trò Manager[cite: 1]. Manager trực tiếp quản lý máy trạng thái, phân rã task và kích hoạt các Subagents. Hoàn toàn không sử dụng MCP Server làm tầng trung gian điều phối.
2. **Tất cả các vai trò chuyên môn là Subagents:** Researcher, Senior Dev, QA và Tech Lead đều là các Subagent với prompt chuyên biệt do Manager khởi tạo.
3. **Quyền công cụ và Web Search đồng nhất:** Mọi agent và subagent đều có quyền truy cập đầy đủ vào bộ công cụ/skill của IDE (Terminal/Bash, File Edit, Read, Grep, LSP) và **Web Search / Internet Fetch** để chủ động tra cứu tài liệu, thư viện, CVE và giải pháp kỹ thuật.
4. **Vòng lặp Phản biện Khắt khe (Lead Review ──► Manager Triage):**
   - Mọi thay đổi về Proposal, Contract, Plan do Researcher, Dev hoặc QA đề xuất bắt buộc phải qua Tech Lead phản biện (Devil's Advocate) nhằm tìm ra lỗ hổng, race condition, breaking change hoặc rủi ro tiềm ẩn.
   - Manager đánh giá báo cáo lỗ hổng từ Lead: nếu là lỗi nghiêm trọng (Blocker / High Risk), Manager đẩy ngược lại cho subagent tương ứng sửa; nếu là rủi ro nhỏ/chấp nhận được, Manager phê duyệt và ghi nhận vào log rủi ro.
5. **Giới hạn cứng tối đa 3 vòng lặp (Hard Cap 3 Rounds):** Áp dụng cho cả `RESEARCH_LOOP` và `PLANNING_LOOP`. Có cơ chế cảnh báo tối khẩn ở vòng 3 để các subagent hành động cẩn trọng.
6. **Dynamic Deterministic Harness do Subagents tự sinh:** Các script kiểm chứng (Red-check test, schema validator, compliance test) được Dev, QA hoặc Lead tự viết/sinh động trong quá trình thực hiện task, chạy trực tiếp qua Terminal tool của IDE.
7. **Đo lường Token & ROI tính năng:** Đo lường token chi tiết theo từng role/pha và bắt buộc đánh giá tính hiệu quả thực tế của feature trước khi triển khai.

---

## 2. Shared Task Memory & Scratchpad (`.agent/tasks/<task_id>/`)

Mỗi task sở hữu một không gian lưu trữ ngữ cảnh cục bộ trong repository để tránh phân mảnh thông tin và tiết kiệm token:

```text
.agent/tasks/<task_id>/
├── memory.json             # File trạng thái: files_read, symbols_read, token accounting, blockers
├── plan_scratchpad.md      # Đề xuất/Plan đang thảo luận kèm lịch sử diff
├── reviews.md              # Báo cáo phản biện của Lead & quyết định triage của Manager
├── role_summaries/         # Tóm tắt hoạt động cô đọng của từng vai trò sau mỗi vòng
│   ├── researcher.log.md
│   ├── senior_dev.log.md
│   ├── qa.log.md
│   └── tech_lead.log.md
└── generated_harness/      # Các script kiểm tra do Dev/QA/Lead tự sinh
    ├── verify_contract.py
    └── run_red_check.sh
```

### Cấu trúc dữ liệu trong `memory.json`:
```json
{
  "task_id": "TASK-104",
  "base_commit": "a1b2c3d4",
  "current_phase": "RESEARCH_LOOP",
  "active_round": 1,
  "max_rounds": 3,
  "files_read": ["src/auth/service.py"],
  "symbols_read": [
    {
      "name": "AuthService.login",
      "sha256": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
    }
  ],
  "open_blockers": [],
  "token_budget": {
    "max_allowed": 150000,
    "consumed_total": 24500,
    "breakdown_by_phase": {
      "research": 24500,
      "planning": 0,
      "implementation": 0,
      "testing": 0
    },
    "breakdown_by_role": {
      "researcher": 11200,
      "tech_lead": 7800,
      "manager": 5500,
      "senior_dev": 0,
      "qa": 0
    }
  }
}
```

---

## 3. Quy Trình Vòng Lặp & Cơ Chế Phản Biện (Review Loops)

Quy trình phản biện được áp dụng thống nhất cho hai giai đoạn then chốt: **Nghiên cứu giải pháp (`RESEARCH_LOOP`)** và **Lập kế hoạch thực thi (`PLANNING_LOOP`)**.

```text
                 ┌─────────────────────────────────────────────────────────────┐
                 │                                                             │
                 ▼                                                             │
        [SUBAGENT DRAFT] (Researcher hoặc Dev/QA soạn Proposal / Plan)         │ (Nếu có Blocker & Vòng < 3)
                 │                                                             │
                 ▼                                                             │
        [TECH LEAD REVIEW] (Tech Lead đóng vai phản biện / Devil's Advocate)   │
                 │                                                             │
                 ▼                                                             │
        [MANAGER TRIAGE] (Manager đánh giá mức độ ảnh hưởng thực tế)           │
                 ├── Có Blocker & Vòng < 3 ────────────────────────────────────┘
                 ├── Có Blocker & Vòng = 3 ──► ESCALATE_TO_USER / ABORT
                 └── Không có Blocker (hoặc rủi ro nhỏ) ──► APPROVED
```

### 3.1 Quy tắc giới hạn 3 vòng & Cảnh báo vòng cuối (Final-Round Warning)
* **Vòng 1 & 2:** Lead chỉ ra các lỗ hổng kỹ thuật (gắn kèm `issue_id`); Manager yêu cầu Subagent sửa đổi theo các blocker trọng tâm.
* **Vòng 3 (Cảnh báo tối khẩn):** Trước khi bước vào vòng 3, Manager chèn cảnh báo bắt buộc vào context của subagent:
  > **CẢNH BÁO: ĐÂY LÀ VÒNG CUỐI CÙNG (3/3).**  
  > Nếu vòng này vẫn còn blocker kỹ thuật không thể giải quyết hoặc proposal/plan không chứng minh được tính khả thi, tác vụ sẽ bị hủy hoặc chuyển sang hỏi ý kiến người dùng. Yêu cầu subagent tối giản giải pháp, ưu tiên phương án an toàn nhất, nêu rõ mọi trade-off. Yêu cầu Lead chỉ giữ lại các blocker chí mạng thực sự.
* **Xử lý khi vòng 3 thất bại:** Nếu hết vòng 3 mà Manager vẫn xác định còn blocker chí mạng, chuyển sang trạng thái `ESCALATE_TO_USER` kèm báo cáo so sánh các phương án để người dùng quyết định.

### 3.2 Tiêu chí phản biện chi tiết theo vai trò
* **Đối với Researcher (Proposal):**
  - **Lead:** Soi xung đột phiên bản, giấy phép bản quyền (license), overhead khi build, rủi ro bảo mật (CVE), và độ khớp với kiến trúc hiện có.
  - **Manager:** Đánh giá xem có nhất thiết phải dùng thư viện ngoài không, hay có thể tự code đơn giản trong nội bộ.
* **Đối với Senior Dev (Plan & Contract):**
  - **Lead:** Soi lỗ hổng thiết kế, race condition, rò rỉ bộ nhớ, phá vỡ contract cũ, xử lý lỗi thiếu sót ở edge cases.
  - **Manager:** Đánh giá tính khả thi theo thời gian và phạm vi tác vụ; chặn việc over-engineering.
* **Đối với QA (Test Plan & Test Cases):**
  - **Lead:** Soi độ bao phủ UAC, các ca kiểm thử hời hợt (vacuous tests), thiếu characterization test khi refactor, thiếu kiểm thử ranh giới.
  - **Manager:** Đánh giá xem test suite có quá nặng nề làm nghẽn pipeline kiểm thử không.

---

## 4. Đánh Giá Hiệu Quả Tính Năng (ROI Gate) & Quản Lý Token

### 4.1 Bảng đánh giá tính khả thi & hiệu quả (Feature Viability Gate)
Trước khi phê duyệt bất kỳ proposal nghiên cứu nào, Lead và Manager bắt buộc hoàn thành bảng đánh giá sau trong `reviews.md`:

| Tiêu chí | Câu hỏi kiểm tra | Đạt / Không đạt | Ghi chú |
| :--- | :--- | :--- | :--- |
| **Tính tất yếu** | Có thể giải quyết bằng < 50 dòng code tự viết mà không cần thêm package không? | Đạt / Cảnh báo | Ưu tiên không thêm dependency |
| **Chi phí bảo trì** | Package có bảo đảm duy trì thường xuyên, ít CVE, kích thước nhỏ gọn không? | Đạt / Không đạt | Không dùng package không rõ nguồn gốc |
| **Độ phức tạp (Delta)** | Thay đổi có làm vỡ contract cũ hoặc làm rối luồng dữ liệu không? | Đạt / Cảnh báo | Cần giữ backward compatibility |
| **Hiệu năng & Tài nguyên**| Có gây nghẽn I/O, tốn RAM đột biến hoặc cần kết nối dịch vụ ngoài không? | Đạt / Không đạt | Phải chạy an toàn trong môi trường local |

### 4.2 Chiến lược đo lường và tiết kiệm Token
1. **Theo dõi chi tiết (Token Tracking):** Ghi nhận token tiêu thụ sau mỗi lượt phản biện vào `memory.json`.
2. **Context Compression:** Sau mỗi vòng phản biện, Manager và các Subagent chỉ đọc file tóm tắt trong `role_summaries/` và diff của plan trong `plan_scratchpad.md`, không đọc lại toàn bộ lịch sử hội thoại dạng raw text.
3. **LSP & Targeted Reading:** Subagents dùng LSP/Grep để đọc đúng chữ ký và thân hàm liên quan, tránh nạp toàn bộ file lớn vào ngữ cảnh prompt.
4. **Hard Stop:** Khi tổng token vượt 80% ngân sách tối đa của task mà chưa xong Plan, hệ thống tự động tạm dừng và yêu cầu User can thiệp.

---

## 5. Tự Sinh và Chạy Deterministic Scripts (Generated Harness)

Thay vì thiết lập sẵn framework test cố định, subagents tự động sinh script kiểm chứng trong thư mục `.agent/tasks/<task_id>/generated_harness/`:

1. **Senior Dev / Lead tạo Contract Verification Script:**
   - Khi chốt interface/contract, Dev hoặc Lead tạo script ngắn (ví dụ: `verify_contract.py`) để kiểm tra tính toàn vẹn của kiểu dữ liệu hoặc JSON Schema.
2. **QA tạo Red-Check Runner Script:**
   - QA viết test và đồng thời viết script `run_red_check.sh`. Script chạy test trên skeleton code[cite: 1] nhằm xác nhận:
     - Lỗi bắt buộc phải là `AssertionError` hoặc `NotImplementedError` (Red hợp lệ)[cite: 1].
     - Từ chối các lỗi cú pháp (`SyntaxError`), lỗi import hoặc test pass ngay từ đầu (vacuous test)[cite: 1].
3. **Thực thi trực tiếp qua Terminal:**
   - Các Subagent sử dụng tool `Bash`/`Terminal` của Antigravity để chạy script, lưu kết quả/log vào scratchpad để Manager làm căn cứ duyệt trạng thái.

---

## 6. Máy Trạng Thái Toàn Diện (State Machine v6.1)

```text
                     ROUTING
                        │
      ┌─────────────────┴─────────────────┐
      ▼ (Lightweight Mode)                ▼ (Full Pipeline Mode)
  T0 / T1                             UAC_CONFIRM
      │                                   │
      │                                   ▼
      │                       ┌──► RESEARCH_DRAFT (Researcher + WebSearch)
      │                       │           │
      │        RESEARCH_LOOP  │           ▼
      │        (Max 3 rounds) ├─── RESEARCH_REVIEW (Lead phản biện)
      │                       │           │
      │                       └─── RESEARCH_TRIAGE (Manager quyết định)
      │                                   │ (Proposal Approved)
      │                                   ▼
      │                           CONTRACT_DRAFTING
      │                                   │
      │                                   ▼
      │                           CONTRACT_SKELETON (Tự sinh Stub code)
      │                                   │
      │                                   ▼
      │                       ┌──► PLANNING_DRAFT (Dev Plan & QA Test Plan)
      │                       │           │
      │        PLANNING_LOOP  │           ▼
      │        (Max 3 rounds) ├─── PLAN_REVIEW (Lead phản biện tìm lỗ hổng)
      │                       │           │
      │                       └─── PLAN_TRIAGE (Manager quyết định)
      │                                   │ (Plan Approved)
      │                                   ▼
      │                           PARALLEL EXECUTION:
      │                           ├── Senior Dev: Viết code trong src/
      │                           └── QA: Viết test trong tests/ & Chạy Red Check Harness
      │                                   │
      └───────────────────────────┬───────┘
                                  ▼
                             CODE_REVIEW (Lead review diff toàn diện)
                                  │
                                  ▼
                            LOCAL_TEST_GATE (Chạy suite test, linter, typecheck)
                                  │
                                  ▼
                            HUMAN_APPROVAL (User duyệt diff) ──► MERGED
```

---

## 7. Tích Hợp Linh Hoạt Vào Dự Án Cụ Thể (Opt-in Integration)

Hệ thống được thiết kế dạng cấu hình nhẹ đặt tại root của repository:

```text
your-project/
├── .agent/
│   ├── config.json             # File cấu hình bật/tắt tính năng theo repo
│   └── workflows/              # Workflow definitions cho Antigravity
│       ├── manager_flow.md
│       └── subagent_profiles.md
```

### 7.1 Cấu hình `.agent/config.json`
```json
{
  "mode": "auto",
  "features": {
    "enable_research_loop": false,
    "enable_contract_first": true,
    "enable_qa_red_check": true,
    "max_review_rounds": 3
  },
  "token_budget_per_task": 150000,
  "allow_web_search": true
}
```

### 7.2 Các chế độ vận hành (Operational Modes)
1. **Lightweight Mode (Mặc định cho các task thông thường):**
   - **Tắt:** `RESEARCH_LOOP` và `CONTRACT_SKELETON`.
   - **Luồng chạy:** User yêu cầu → Manager giao việc trực tiếp cho Dev → QA viết test bổ sung → Lead review nhanh diff → User duyệt.
   - **Phù hợp:** Sửa bug, thay đổi logic nhỏ, chỉnh sửa UI, viết thêm unit test đơn giản.
2. **Full Pipeline Mode (Dành cho task phức tạp, đổi kiến trúc):**
   - **Bật đầy đủ:** Cả `RESEARCH_LOOP` lẫn `PLANNING_LOOP` (mỗi vòng tối đa 3 lượt phản biện), chạy Contract-First và Red-Check Harness.
   - **Kích hoạt:** Khi user chỉ định cờ `--mode=full` hoặc Router phát hiện thay đổi kiến trúc/chạm vào các module nhạy cảm.
3. **Interactive Research Opt-in:**
   - Khi Router nhận thấy task cần tìm hiểu giải pháp mới, Manager sẽ hỏi xác nhận người dùng:
     > *"Tác vụ này có thể cần khảo sát thư viện/công nghệ bên ngoài. Bạn có muốn kích hoạt Researcher Subagent không? (Ước tính tiêu tốn ~20.000 - 30.000 tokens)"*
   - Chỉ khi người dùng đồng ý thì `RESEARCH_LOOP` mới được khởi chạy.

---