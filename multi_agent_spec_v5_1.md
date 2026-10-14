# Đặc Tả Kiến Trúc Hệ Thống Multi-Agent Kỹ Thuật Phần Mềm (v5.1)

Bản v5 kế thừa v4 (sửa lỗi logic, mâu thuẫn và chỗ nói quá của v3) và bổ sung: quyền mạng có kiểm soát cho Tech Lead, kiến trúc triển khai dạng plugin + MCP server, và bước tạo Environment Fact Sheet cho Researcher. Bản v5.1 sửa thêm bốn lỗi thực thi: bế tắc Red→Green, vòng lặp stale dây chuyền, sandbox ngắt mạng thiếu build dependency, và contract thiếu cưỡng chế runtime. Mục tiêu là **giảm thiểu** rủi ro (ảo giác, chuỗi cung ứng, prompt injection, stale artifact, triage sai), không phải "loại trừ triệt để".

## 1. Nguyên Tắc Thiết Kế

1. **LLM đề xuất và phân tích; công cụ tất định hoặc con người quyết định** ở mọi điểm có hậu quả lớn (tồn tại package, mức nghiêm trọng bảo mật, merge).
2. **Mức nghiêm trọng chỉ có thể bị nâng bởi LLM, không bị hạ.** Chỉ con người mới được suppress một finding, kèm lý do ghi vào audit.
3. **Mọi dữ liệu từ bên ngoài là không đáng tin**, kể cả sau khi lọc. Bảo vệ thật sự là giới hạn thiệt hại nếu agent bị lừa (không secret, không egress, quyền ghi hẹp), không phải bộ lọc ngôn ngữ.
4. **Mọi vòng lặp có giới hạn cứng nằm trong code của Orchestrator**, không nằm trong prompt.
5. **Xây theo từng cấp độ** và chỉ thêm agent khi benchmark chứng minh nó cải thiện một chỉ số cụ thể (mục 10).

## 2. Định Tuyến 3 Tầng và Guard Lúc Chạy

| Tầng | Dùng cho | Quy trình |
| --- | --- | --- |
| **T0 Fast-track** | Thay đổi nhỏ, rõ ràng (typo, đổi tên biến, vá 1 file) | 1 agent làm việc → chạy test hiện có → SAST → Human Approval (bản rút gọn) |
| **T1 Single agent + Gates** (mặc định khi chưa rõ) | Tác vụ thông thường trong phạm vi hẹp | 1 agent có công cụ → test → SAST → vetting nếu đụng dependency → Human Approval |
| **T2 Full pipeline** | Thêm module, đổi DB, refactor liên module, phụ thuộc mới | Quy trình đầy đủ mục 7 |

**Router chỉ đưa ra tầng dự kiến** dựa trên tín hiệu tĩnh (file User chỉ định, đường dẫn nhắc tới, loại tác vụ). Nếu không chắc thì chọn T1.

**Guard lúc chạy mới là bên quyết định.** Một pre-commit hook trong worktree tính diff **tích lũy theo từng task**; nếu vi phạm bất kỳ điều kiện nào dưới đây, hệ thống dừng tầng hiện tại, giữ lại patch và nâng lên tầng cao hơn:

- Diff tích lũy ≥ 50 dòng hoặc ≥ 3 file (cấu hình được).
- Chạm đường dẫn nhạy cảm: `auth/`, `security/`, `payments/`, `migrations/`, `db/`.
- Chạm file hạ tầng/chuỗi cung ứng: `package.json`, `requirements*.txt`, `pyproject.toml`, lockfile, `Dockerfile*`, `.github/`, CI config, script build, `.env*`, config triển khai.
- Chạm file test, `conftest.py`, fixture hoặc config chạy test.

## 3. Mô Hình Bảo Mật và Phân Quyền

### 3.1 Giả định về mối đe dọa

- Nội dung web, README, comment mã, tài liệu thư viện và mã bên thứ ba đều có thể chứa chỉ dẫn độc hại.
- Một agent bị lừa vẫn có thể sinh code hoặc đề xuất độc hại; hệ thống phải an toàn **ngay cả khi điều đó xảy ra**.

### 3.2 Biện pháp

- **Tách đặc quyền:** agent đọc nội dung ngoài (Researcher) không có quyền repo, shell hay ghi file.
- **Tối thiểu ngữ cảnh (need-to-know):** Researcher chỉ nhận bản tóm tắt yêu cầu và **Environment Fact Sheet** (mục 5.4), đã loại bỏ code, đường dẫn và secret, nhằm hạn chế rò rỉ qua truy vấn web. Mọi truy vấn gửi đi được ghi log.
- **Dữ liệu từ Researcher là không tin cậy:** chỉ nhận JSON theo schema, giới hạn độ dài, và các agent có đặc quyền nhận nó **như dữ liệu được đánh dấu**, không chép nguyên văn vào prompt chỉ dẫn.
- **Không secret, không egress** trong mọi sandbox và worktree. Quét secret (ví dụ gitleaks) trước khi gửi mã tới LLM.
- **Quét diff:** mọi diff do agent tạo bị quét tìm mẫu đáng ngờ (thêm network call, `eval`/`exec`, sửa CI, thêm dependency, mã bị làm rối).
- **Thêm dependency mới hoặc sửa CI luôn cần người duyệt.**
- Senior vẫn **đọc repo và mã bên thứ ba**, nên nó là một đường tấn công còn lại; hai lớp phòng vệ là không egress/secret và duyệt người ở cổng cuối.

### 3.3 Ma trận quyền

| Đối tượng | `src/` | `tests/` (gồm `conftest.py`, fixture) | Config, CI, lockfile, Dockerfile, migrations | Mạng | Thực thi |
| --- | --- | --- | --- | --- | --- |
| **Manager** | Không | Không | Không | Không | Chỉ gọi Orchestrator |
| **Researcher** | Không | Không | Không | Read-only HTTPS qua proxy (mục 3.4) | Cấm |
| **Senior Dev** | Read/Write | **Read-only** | **Read-only**, đề xuất thay đổi qua Orchestrator | Cấm | LSP, type checker, test runner trong sandbox |
| **QA** | Read-only | Read/Write | Read-only | Cấm | Test runner trong sandbox |
| **Tech Lead** | Read-only | Read-only | Read-only | **Read-only HTTPS qua proxy allowlist (mục 3.4)** | Scanner, linter |
| **Con người / pipeline được duyệt** | — | — | **Duy nhất có quyền ghi** (qua Dependency Gate mục 4) | — | — |

Thư mục `contracts/` là read-only với mọi agent (chỉ đổi qua `CONTRACT_AMENDMENT_REQUIRED`); stub trong `src/` do công cụ tất định sinh (mục 6). Quyền được thực thi bằng **quyền hệ thống file, CODEOWNERS, hook và kiểm tra phía server (mục 3.5)**, không bằng prompt.

### 3.4 Chính sách mạng theo vai

| Đối tượng | Mạng | Ghi chú |
| --- | --- | --- |
| **Researcher** | Read-only HTTPS qua proxy | Tìm giải pháp bên ngoài |
| **Tech Lead** | Read-only HTTPS qua proxy | Cần nguồn tra cứu **độc lập** để kiểm chứng Researcher, Senior và QA |
| **Senior, QA** | Cấm | Có quyền ghi nên không được có đường ra ngoài |
| **Sandbox chạy code do agent sinh ra** | Cấm (chỉ có mạng `--internal` tới DB tạm, mục 8.2) | Rủi ro thực thi mã |

Proxy do Orchestrator vận hành (không phải LLM):

- Allowlist domain: tài liệu chính thức, registry, OSV/CVE, issue tracker công khai. Chỉ cho phương thức đọc (GET), chặn mọi thao tác ghi.
- Ghi log mọi truy vấn; giới hạn độ dài URL/query và số yêu cầu mỗi task; quét đầu ra để chặn việc đưa đoạn code, secret hoặc đường dẫn nội bộ vào truy vấn.
- Tech Lead tra cứu **độc lập**, không tái sử dụng link của Researcher, và phải ghi nguồn. Kết quả web của cả hai vai vẫn là **dữ liệu không tin cậy** (mục 3.2).
- Lý do giữ proxy thay vì cắt mạng: Tech Lead đọc toàn bộ code, nên "đọc code + mạng" là kênh rò rỉ tiềm năng; rủi ro này được kiểm soát ở proxy, không cần tước khả năng kiểm chứng của gatekeeper.
- Rủi ro còn lại: rò rỉ từng mảnh nhỏ qua nhiều truy vấn hợp lệ. Giảm bằng giới hạn tần suất, log và kiểm tra bất thường.

### 3.5 Kiến trúc triển khai: Plugin + MCP Server

Plugin không tự động dùng được công cụ của nền tảng chủ (host); khả năng nào được dùng do host cho phép. Vì vậy phần **tất định** phải là code, không phải prompt.

**Thành phần:**

1. **Orchestrator MCP server (code):** state machine, bộ đếm vòng/ngân sách, guard diff, vetting dependency, proxy web, sandbox runner, quét bảo mật, audit chain. Công cụ ví dụ: `route_task`, `collect_env_profile`, `fetch_via_proxy`, `vet_dependency`, `check_diff_guard`, `run_tests`, `run_security_scan`, `transition_state`, `append_audit`, `request_human_approval`.
2. **Định nghĩa vai:** prompt mỏng cho Manager, Researcher, Tech Lead, Senior, QA, kèm danh sách công cụ cho phép.
3. **Cưỡng chế quyền theo đường dẫn:** hook của host, quyền hệ thống file/worktree, CODEOWNERS.

**Nguyên tắc: phân quyền phía server.** Mỗi lời gọi công cụ mang `role` và `task_id`; server từ chối lời gọi không thuộc quyền của vai đó. Bảo mật không phụ thuộc vào tính năng của host. Agent **không chạy shell thô để test**, mà gọi `run_tests`; cô lập và cắt mạng do server đảm nhiệm. Nếu host không tắt được shell/web thô cho một vai, ghi nhận đó là rủi ro còn lại (mục 13).

**Ánh xạ theo host** (chi tiết thay đổi theo phiên bản; xác nhận lại trước khi triển khai):

| Khía cạnh | Claude Code | Antigravity |
| --- | --- | --- |
| Đóng gói | Plugin là thư mục gói skill, agent, hook, MCP server; MCP server của plugin tự khởi động khi bật plugin | Thêm MCP server qua MCP Store hoặc `mcp_config.json`; vai định nghĩa bằng rules/workflow |
| Giới hạn công cụ theo vai | Trường `tools` (allowlist) hoặc `disallowedTools` (denylist) của subagent; `mcpServers` để gắn MCP cho từng subagent | **Chưa xác nhận** có allowlist công cụ theo từng agent; dựa vào phân quyền phía server |
| Manager | Phải là **phiên chính** hoặc orchestrator ngoài (subagent không tạo được subagent khác) | Agent Manager chạy nhiều agent song song; xác nhận cách điều phối khi triển khai |
| Quyền theo đường dẫn | Allowlist chỉ theo công cụ, không theo đường dẫn → dùng hook/quyền file | Dùng quyền file/worktree; chính sách thực thi terminal **không đặt Auto** cho các vai có ghi |
| Mạng | Qua `fetch_via_proxy` | Dùng allowlist URL của browser, và qua `fetch_via_proxy` |

Thiết kế này **độc lập host**: đổi nền tảng chỉ cần viết lại lớp vai và cấu hình quyền, còn MCP server giữ nguyên.

## 4. Kiểm Chứng Dependency (Deterministic Verification)

Áp dụng cho **mọi thay đổi** trong manifest/lockfile, bất kể agent nào đề xuất, và cho **toàn bộ cây dependency đã resolve**, không chỉ package cấp 1.

**Pha A, có mạng, do Orchestrator thực hiện qua proxy (không phải LLM):**

1. Tra registry: tồn tại, phiên bản, ngày phát hành, maintainer, lịch sử đổi chủ, lượt tải.
2. Chấm **điểm rủi ro**: tuổi, lượt tải, độ giống tên package phổ biến (typosquat), thay đổi maintainer gần đây, có install hook hay không. Đây là **tín hiệu để xếp mức xét duyệt**, không phải cổng tuyệt đối: package có điểm rủi ro cao không bị loại tự động mà chuyển cho người duyệt.
3. Ưu tiên allowlist hoặc mirror nội bộ. Ghim phiên bản kèm hash.
4. Chạy trong **builder container cùng base image, kiến trúc CPU và phiên bản runtime với sandbox** (lấy từ Fact Sheet, mục 5.4), có mạng qua proxy, không secret: cài theo lockfile với `--only-binary=:all:` và `--require-hashes` (Python), hoặc `npm ci --ignore-scripts` (Node). **Không tải wheel trên máy host**, vì sai kiến trúc hoặc libc sẽ làm Pha B fallback sang biên dịch từ source.
5. Quét OSV/Trivy trên toàn cây dependency (CVE, malware đã biết).

**Pha B, offline, trong sandbox không mạng và không secret:**

6. Dựng **sandbox image bất biến** từ kết quả bước 4 (ghim digest, cache theo hash lockfile). Pha B chỉ chạy image này và **không cài thêm gì**, rồi **introspection**: xác nhận hàm/class cần dùng tồn tại đúng chữ ký ở phiên bản đã ghim.
7. Chạy một smoke test tối thiểu gọi đúng API được đề xuất.

Kết quả nhị phân `DEP_VERIFIED` hoặc `DEP_FAILED: <reason>`. Ngoại lệ chỉ do con người cấp, có ghi lý do.

**Package chỉ có sdist, cần biên dịch hoặc có addon native** (ví dụ một số thư viện C-extension) không được tự động chấp nhận: biên dịch là chạy mã build tùy ý. Chúng chỉ được xử lý trong builder image có công cụ biên dịch, cô lập, **và cần người duyệt**. Ưu tiên base image Debian slim (glibc) thay vì Alpine để wheel `manylinux` chạy được.

## 5. Tri Thức Mã Nguồn và Artifact

### 5.1 Tầng đọc mã

- **LSP** (pyright, typescript-language-server) giúp tra cứu định nghĩa và tham chiếu chính xác cho phần phân tích được tĩnh. Nó **không đảm bảo 100%** với import động, reflection, dependency injection hay cấu hình lúc chạy; khi gặp các trường hợp này agent phải đọc mã và ghi rõ giả định.
- Khi lập kế hoạch có thể dùng skeleton/interface, nhưng **mọi khẳng định về hành vi của một hàm trong plan chỉ được đưa ra sau khi đã đọc thân hàm đó**.
- Khi viết và review mã, bắt buộc đọc đầy đủ thân các file sẽ sửa **và** chạy phân tích tác động: các nơi gọi hàm bị đổi (qua LSP find-references), để phát hiện file nằm ngoài danh sách Target Files do plan khai báo.

### 5.2 Cache

- Mỗi entry gắn `sha256(content)`; tự vô hiệu khi file đổi.
- Lợi ích chính của lớp này là **giảm token** (cung cấp tóm tắt/symbol thay vì raw file), không phải giảm I/O đĩa.

### 5.3 Stale artifact và lệch kế hoạch

Mỗi artifact (Contract, Plan, Test Plan, Review) ghi:

- `base_commit`: commit gốc của nhánh chính, **ghim suốt vòng đời task**.
- `symbols_read`: các symbol (hàm, class, type, hằng) mà artifact thực sự dựa vào, kèm `sha256` của chữ ký và thân. `files_read` vẫn được lưu để truy vết, nhưng việc quyết định stale dựa trên symbol, vì băm cả file làm các file dùng chung (`types.ts`, `models.py`, `constants.py`, `utils.py`) mất hiệu lực oan.

**Quy tắc:**

1. **Đồng bộ với `main` chỉ tại hai điểm cố định:** trước `CODE_REVIEW` và trước `HUMAN_APPROVAL`. Không đồng bộ liên tục.
2. **Thay đổi do chính commit của task không làm artifact stale.** Nhưng nếu Senior sửa file ngoài tập Target Files của plan, hoặc đổi chữ ký công khai ngoài contract (guard diff phát hiện), hệ thống vào `PLAN_DEVIATION`: review diff của phần lệch, soạn **phụ lục plan**, QA và Lead chỉ cập nhật phần bị ảnh hưởng. **Không hủy hay làm lại toàn bộ plan.**
3. **Thay đổi từ bên ngoài task** (người khác merge vào `main`) chạm symbol trong `symbols_read` thì vào `STALE_REVALIDATION`: re-validation theo diff, chỉ xét lại phần bị ảnh hưởng.
4. **Giới hạn chống vòng lặp:** `PLAN_DEVIATION` và `STALE_REVALIDATION` mỗi loại tối đa 2 lần mỗi task, tính vào ngân sách tổng; vượt thì `ESCALATE_TO_USER`.

### 5.4 Environment & Project Fact Sheet (cho Researcher)

Researcher không có quyền đọc repo, nên **không thể lập đề xuất đúng nếu không biết môi trường**. Thông tin này do **công cụ tất định** cung cấp (`collect_env_profile`), không do LLM tự đọc repo.

**Nguồn tự động (từ repo/cấu hình):** runtime và phiên bản (Python/Node...), OS và kiến trúc CPU, package manager, danh sách dependency đã resolve từ lockfile, framework, base image trong Dockerfile, môi trường CI, đích triển khai, ràng buộc license.

**Nguồn từ User (chỉ User biết):** thiết bị hoặc nền tảng đích, GPU/RAM, yêu cầu chạy offline, ngân sách, ràng buộc vận hành. Thu bằng **bảng câu hỏi cố định** ở bước `UAC_CONFIRM`.

**Luôn loại bỏ:** mã nguồn, secret, đường dẫn tuyệt đối, tên nội bộ.

**Quy tắc sử dụng:**

- Researcher đề xuất giải pháp **có điều kiện theo fact sheet** và phải trả kèm **bảng tương thích** (phiên bản runtime, OS, dependency xung đột) và danh sách **giả định chưa xác nhận**.
- Thiếu dữ kiện thì Researcher gửi `NEED_INFO(field)` với `field` thuộc danh sách trường cho phép; Orchestrator trả lời từ công cụ hoặc hỏi User. Researcher **không** được mở rộng quyền đọc repo.
- Fact sheet có `sha256` và gắn phiên bản như artifact; đổi lockfile hoặc cấu hình môi trường thì đánh dấu stale.
- **Phân vai:** Researcher lo phương án bên ngoài theo điều kiện môi trường; Tech Lead (có quyền đọc repo) kiểm tra độ khớp với code thật ở `ARCH_ASSESSMENT`. Phần giả định mà Researcher không thể biết sẽ được giải quyết tại đó, không được giấu.

## 6. Hợp Đồng Độc Lập (Contract-First)

1. **UAC (User Acceptance Criteria):** Manager trích xuất và **User xác nhận** trước khi sang bước tiếp theo (`UAC_CONFIRM`). Đây là nguồn sự thật nghiệp vụ.
2. **Interface Contract là file máy đọc được:** Senior soạn trong `contracts/` (Pydantic, TypeScript types, JSON Schema hoặc OpenAPI). **Tech Lead duyệt đối chiếu với UAC.** Sau khi duyệt, contract được băm và `contracts/` là read-only với Senior và QA.
3. **Contract Skeleton (tất định):** một công cụ sinh type và **stub** vào `src/` từ contract (đúng tên, đúng chữ ký, thân `raise NotImplementedError` hoặc tương đương), commit thành `skeleton_commit`, rồi chạy type checker để bảo đảm skeleton hợp lệ. Code của Senior phải dùng type sinh từ contract thay vì tự khai báo lại.
4. **Song song độc lập:** QA viết test từ **UAC + Contract đã duyệt**; Senior implement trên skeleton.
5. **Red check (tất định)** chạy trên `skeleton_commit` trong worktree riêng, không chứa code đang dở của Senior. Phán quyết dựa trên loại kết quả (đọc báo cáo JUnit/exception), không dựa vào "fail là được":

   | Kết quả trên skeleton | Phán quyết |
   | --- | --- |
   | Lỗi thu thập (`ImportError`, `SyntaxError`, lỗi collection) | **Từ chối**, QA sửa test |
   | Import symbol không có trong contract (kiểm tra bằng AST) | **Từ chối** |
   | Fail do `AssertionError` hoặc `NotImplementedError` từ stub | **Hợp lệ (Red)** |
   | Pass ngay trên skeleton | **Vô nghĩa (vacuous)**: loại, hoặc QA giải trình đó là test đặc tả hành vi cũ |

   - Loại test quyết định kỳ vọng: test tính năng mới và test tái hiện bug phải Red. **Characterization test cho refactor phải pass trên baseline gốc** (trước skeleton) và vẫn pass sau khi sửa.
   - Mỗi test ánh xạ tới ít nhất một mục UAC (truy vết); test không có ánh xạ bị gắn cờ.
   - Chạy lại test nhiều lần để phân biệt flaky với lỗi thật; test flaky không dùng làm tiêu chí pass.
   - Red check không chứng minh test "đúng nghiệp vụ". Lớp bổ sung là truy vết UAC và mutation testing cho module quan trọng.
6. **Cưỡng chế contract (tất định, không do QA viết):**
   - Cổng kiểm tra kiểu bắt buộc (pyright/mypy strict, `tsc`).
   - Harness `CONTRACT_COMPLIANCE`: gọi implementation và validate đầu vào/đầu ra theo schema (kiểu, định dạng như `datetime` so với chuỗi ISO-8601, nullable so với bắt buộc). Có thể kết hợp property-based testing sinh dữ liệu từ schema (ví dụ Hypothesis, Schemathesis cho OpenAPI).
   - **Mock và fixture của QA phải được sinh từ contract hoặc validate qua cùng schema.** Với dịch vụ ngoài, dùng phản hồi thật đã ghi lại (cassette) hoặc contract test với nhà cung cấp, không dựa vào hình dung của QA.
   - **Ít nhất một integration test không mock** (module thật nối với nhau, DB tạm) trước `HUMAN_APPROVAL`, vì unit test dùng mock pass không chứng minh việc ghép nối.
   - Validate runtime tại ranh giới module có thể bật trong test; bật ở production tùy chi phí.
7. Senior không có quyền sửa test hoặc cấu hình chạy test. Nếu contract sai hoặc thiếu: `CONTRACT_AMENDMENT_REQUIRED`, quay về Tech Lead duyệt lại; skeleton được sinh lại và các kết quả Red check phụ thuộc bị vô hiệu.

Giới hạn: schema chỉ bảo đảm **hình dạng**, không bảo đảm **ngữ nghĩa**. Hiểu sai nghiệp vụ vẫn chỉ bị bắt bởi test dựa trên UAC và người duyệt.

## 7. Máy Trạng Thái (T2 Full Pipeline)

### 7.1 Sơ đồ

```
ROUTING ──► (T0 / T1: xem mục 2)
   │
   ▼ T2
UAC_CONFIRM ──► ENV_PROFILE ──► RESEARCH ──► RESEARCH_VETTING ──► ARCH_ASSESSMENT ──► USER_DECISION
                                   ▲               │ (DEP_FAILED)                           │
                                   └───────────────┘                                        ▼
                                                                                   CONTRACT_DRAFTING
                                                                                            │
                                                                                            ▼
                                                                                    CONTRACT_REVIEW
                                                                                            │
                                                                                            ▼
                                                                                   CONTRACT_SKELETON
                                                                                            │
                                                                                            ▼
                                                                               PLANNING_LOOP ◄─► TRIAGING
                                                                                            │
                                                                                            ▼
                                                                                     PLAN_APPROVED
                                                                                            │
                                                                      ┌─────────────────────┴──────────────────────┐
                                                                      ▼ (Senior)                                   ▼ (QA)
                                                                IMPLEMENTING                          TEST_AUTHORING ──► RED_CHECK
                                                                      └─────────────────────┬──────────────────────┘
                                                                                            ▼
                                                                                       CODE_REVIEW
                                                                                            │
                                                                                            ▼
                                                                                     SANDBOX_TESTING
                                                                                            │
                                                                                            ▼
                                                                                     SECURITY_GATE
                                                                                            │
                                                                                            ▼
                                                                                     HUMAN_APPROVAL
                                                                                      │          │
                                                                                      ▼          ▼
                                                                                   MERGED   HUMAN_REJECTED
```

Các đường lỗi và quay lui (`TEST_FAILED`, `PLAN_DEVIATION`, `STALE_REVALIDATION`, `PLAN_INVALIDATED`, `CONTRACT_AMENDMENT_REQUIRED`, `SCOPE_CHANGE_MIDWAY`, `ESCALATE_TO_USER`, `ABORTED`) có thể xuất hiện từ nhiều trạng thái và được mô tả trong bảng 7.2.

### 7.2 Bảng trạng thái

| Trạng thái | Điều kiện vào | Xử lý và giới hạn | Trạng thái kế tiếp |
| --- | --- | --- | --- |
| `ROUTING` | Nhận task | Router tĩnh chọn tầng dự kiến; guard lúc chạy có thể nâng tầng | T0 / T1 / `UAC_CONFIRM` |
| `UAC_CONFIRM` | Bắt đầu T1/T2 | Manager soạn UAC, **User xác nhận**; thu các dữ kiện môi trường chỉ User biết | `ENV_PROFILE` |
| `ENV_PROFILE` | UAC đã xác nhận | `collect_env_profile` tạo Environment Fact Sheet (mục 5.4), User xác nhận phần thiếu | `RESEARCH`, hoặc `CONTRACT_DRAFTING` nếu không cần nghiên cứu |
| `RESEARCH` | Bài toán mở / dependency mới | Researcher dựa trên fact sheet, trả JSON có bằng chứng, bảng tương thích và giả định; `NEED_INFO` theo whitelist; tối đa 2 lần nghiên cứu lại | `RESEARCH_VETTING` |
| `RESEARCH_VETTING` | Có đề xuất | Chạy mục 4 | `ARCH_ASSESSMENT` hoặc `RESEARCH` (`DEP_FAILED`) |
| `ARCH_ASSESSMENT` | Dependency đã verified | Tech Lead đánh giá kiến trúc, trade-off | `USER_DECISION` |
| `USER_DECISION` | Có phương án đã thẩm định | User chốt hoặc yêu cầu thêm | `CONTRACT_DRAFTING` hoặc `RESEARCH` |
| `CONTRACT_DRAFTING` | Phương án đã chốt | Senior soạn contract | `CONTRACT_REVIEW` |
| `CONTRACT_REVIEW` | Có contract trong `contracts/` | Lead đối chiếu với UAC; băm contract khi duyệt | `CONTRACT_SKELETON` hoặc `CONTRACT_DRAFTING` |
| `CONTRACT_SKELETON` | Contract đã duyệt | Công cụ tất định sinh type và stub vào `src/`, commit `skeleton_commit`, chạy type checker | `PLANNING_LOOP`, hoặc `CONTRACT_DRAFTING` nếu contract không sinh được skeleton hợp lệ |
| `PLANNING_LOOP` | Contract đã duyệt | Senior lập Plan, QA lập Test Plan, Lead review. Gate bảo mật ở đây chỉ gồm **vetting dependency và checklist threat** (không có SAST vì chưa có code) | `TRIAGING` hoặc `PLAN_APPROVED` |
| `TRIAGING` | Có vấn đề từ Lead | Mỗi vấn đề có `issue_id`. Luật cứng ở mục 7.3 | `PLANNING_LOOP` |
| `PLAN_APPROVED` | Lead + Manager duyệt, không còn blocker | Ghim `base_commit`, ghi `symbols_read` | `IMPLEMENTING` và `TEST_AUTHORING` (song song) |
| `IMPLEMENTING` | Plan được duyệt | Senior ghi `src/` trên skeleton, dùng type sinh từ contract; guard diff và type checker bật | `CODE_REVIEW` (cần cả `RED_CHECK` đạt) |
| `TEST_AUTHORING` | Plan được duyệt | QA ghi `tests/` trên worktree riêng; mock/fixture sinh từ contract; truy vết UAC | `RED_CHECK` |
| `RED_CHECK` | Test viết xong | Chạy test trên `skeleton_commit` và phân loại kết quả theo mục 6 | `CODE_REVIEW` (khi Senior cũng xong) hoặc `TEST_AUTHORING` (tối đa 3 lần, quá thì `ESCALATE_TO_USER`) |
| `CODE_REVIEW` | Code xong và `RED_CHECK` đạt | Đồng bộ với `main` (điểm cố định thứ nhất, mục 5.3); Lead review diff so với Plan | `SANDBOX_TESTING`, `IMPLEMENTING` (tối đa 3 lần), hoặc `PLAN_DEVIATION` |
| `SANDBOX_TESTING` | Review đạt | Chạy test (mục 8), type check, harness `CONTRACT_COMPLIANCE`, ít nhất một integration test không mock | `SECURITY_GATE` hoặc `TEST_FAILED` |
| `SECURITY_GATE` | Test pass | SAST (Semgrep/Bandit), Trivy/OSV, quét secret, quét diff | `HUMAN_APPROVAL` hoặc `TEST_FAILED` |
| `TEST_FAILED` | Test hoặc gate fail | Phân loại: lỗi code hoặc vi phạm contract → Senior sửa; contract sai → `CONTRACT_AMENDMENT_REQUIRED`; plan sai → re-plan. Tối đa 3 lần | `IMPLEMENTING`, `CONTRACT_AMENDMENT_REQUIRED` hoặc `PLAN_INVALIDATED` |
| `CONTRACT_AMENDMENT_REQUIRED` | Contract sai hoặc thiếu (từ review hoặc `TEST_FAILED`) | Lead duyệt thay đổi theo UAC; sinh lại skeleton; vô hiệu các kết quả Red check phụ thuộc | `CONTRACT_REVIEW` |
| `PLAN_INVALIDATED` | Sửa 3 lần vẫn fail / lỗi do plan | Giữ patch làm tham khảo, hủy nhánh. Chọn điểm quay lại theo nguyên nhân: contract sai → `CONTRACT_DRAFTING`; hướng giải pháp sai → `USER_DECISION` | như bên |
| `STALE_REVALIDATION` | Thay đổi **ngoài task** chạm symbol trong `symbols_read` (mục 5.3) | Re-validation theo diff; tối đa 2 lần mỗi task | Trạng thái trước đó |
| `PLAN_DEVIATION` | Senior sửa ngoài Target Files của plan hoặc đổi chữ ký công khai ngoài contract | Review diff phần lệch, soạn phụ lục plan; QA và Lead cập nhật phần bị ảnh hưởng, không làm lại plan; tối đa 2 lần mỗi task | Trạng thái trước đó |
| `SCOPE_CHANGE_MIDWAY` | User đổi yêu cầu | Lưu patch, **đánh giá tác động**: chỉ đổi chi tiết → amend plan; đổi UAC hoặc lựa chọn giải pháp → quay về điểm tương ứng | `UAC_CONFIRM` / `PLANNING_LOOP` |
| `HUMAN_APPROVAL` | Mọi gate pass | Báo cáo theo mẫu mục 9 | `MERGED` hoặc `HUMAN_REJECTED` |
| `HUMAN_REJECTED` | User từ chối | Ghi lý do; User chọn: sửa tiếp (`IMPLEMENTING`), đổi plan, hoặc hủy | tương ứng / `ABORTED` |
| `ESCALATE_TO_USER` | Vi phạm giới hạn, fail-fast, ngân sách cạn | Gửi tóm tắt điểm bất đồng và các lựa chọn | Theo quyết định của User |
| `MERGED`, `ABORTED` | Kết thúc | Ghi audit | — |

### 7.3 Giới hạn cứng

**Ngân sách tổng cho mỗi task** (giá trị mặc định, cấu hình được): tối đa 40 lần chuyển trạng thái, X token, Y phút. Hết ngân sách → `ESCALATE_TO_USER`. Điều này chặn việc các vòng 3 lần lồng nhau nhân lên. `STALE_REVALIDATION` và `PLAN_DEVIATION` mỗi loại tối đa 2 lần mỗi task; vượt thì `ESCALATE_TO_USER`.

**Fail-fast theo `issue_id`** trong `PLANNING_LOOP`:

- Sau vòng 2, nếu số blocker đang mở **không giảm** so với vòng 1, **hoặc** có vấn đề bị mở lại, **hoặc** một `issue_id` bị Senior và Lead tranh chấp 2 lần → `ESCALATE_TO_USER` ngay, không chờ vòng 3.
- Chỉ số blocker mới xuất hiện hợp lệ (Lead soi sâu hơn) được ghi nhận riêng và không tự động tính là "không tiến triển".

**Phân loại mức nghiêm trọng (triage):**

- Mức nghiêm trọng lấy từ **severity của công cụ** (Semgrep ERROR, Bandit HIGH, Trivy HIGH/CRITICAL; CVSS chỉ áp dụng cho CVE đã biết).
- Các loại bắt buộc là blocker: lỗ hổng bảo mật, nguy cơ mất dữ liệu, phá vỡ API công khai. LLM được **nâng** mức khi nghi ngờ; **Manager không được hạ** mức và không được đưa vào backlog.
- Suppress finding chỉ do con người, ghi lý do và thời hạn.
- Lưu ý: SAST không bắt được lỗi logic nghiệp vụ và phân quyền. "SAST sạch" **không** có nghĩa là an toàn; phần này dựa vào review của Lead và người duyệt.

## 8. Sandbox và Cơ Sở Dữ Liệu

### 8.1 Lệnh chạy test (image dựng sẵn, ghim digest, đã cài sẵn pytest, pytest-timeout và dependency đã vetting)

```bash
timeout --signal=KILL 300 docker run --rm \
  --network none \
  --read-only \
  --cap-drop ALL \
  --security-opt no-new-privileges \
  --user 1000:1000 \
  --memory 512m --memory-swap 512m \
  --cpus 1.0 --pids-limit 64 \
  --tmpfs /tmp:rw,nosuid,size=64m \
  --tmpfs /work:rw,nosuid,size=128m \
  -v "$WORKTREE/src:/app/src:ro" \
  -v "$WORKTREE/tests:/app/tests:ro" \
  -w /app \
  -e PYTHONDONTWRITEBYTECODE=1 \
  -e PYTHONPATH=/app/src \
  sandbox-python@sha256:<DIGEST> \
  pytest -p no:cacheprovider --basetemp=/work --timeout=60 /app/tests
```

Ghi chú: `timeout` bên ngoài bảo đảm giới hạn tổng; `--timeout=60` là giới hạn từng test. Nếu một thư viện cần thực thi từ `/tmp`, nới `noexec` có kiểm soát thay vì bỏ cờ khác.

### 8.2 Test cần DB hoặc dịch vụ

`--network none` không đủ cho integration test. Dùng một mạng Docker `--internal` (không ra Internet) chứa DB tạm, tạo mới cho mỗi lần chạy và hủy sau đó.

### 8.3 Migration và rollback

- **Agent không bao giờ chạy migration trên DB thật.** Migration chỉ chạy trên DB tạm trong sandbox; đưa lên môi trường thật là việc của pipeline triển khai riêng sau khi con người duyệt.
- Thử cả `up` và `down` trên DB tạm có dữ liệu mẫu. Lưu ý `down` **không khôi phục được dữ liệu đã mất** (ví dụ DROP COLUMN), nên các thay đổi phá hủy phải theo mẫu expand/contract (thêm → chuyển dữ liệu → bỏ ở lần sau) và cần sao lưu trước khi triển khai.
- Mọi lời gọi ra dịch vụ ngoài (Stripe, AWS, DB thật) bị chặn bằng sandbox; test dùng mock/stub trong `tests/conftest.py` (do QA sở hữu).
- Mỗi task chạy trên `git worktree` riêng, nhánh tạm.

### 8.4 Dựng sandbox image

- Sandbox image được dựng ở **builder container** (mục 4, bước 4 và 6) có cùng base image, kiến trúc CPU và phiên bản runtime với môi trường chạy test, rồi ghim digest. Pha chạy test chỉ dùng image này, không cài thêm gì, nên không phát sinh biên dịch trong môi trường ngắt mạng.
- Image cache theo hash lockfile; đổi lockfile thì dựng lại và vetting lại.
- Đích kiến trúc lấy từ Environment Fact Sheet; nếu cần chạy trên nhiều kiến trúc thì dựng image riêng cho từng kiến trúc.

## 9. Phê Duyệt Của Con Người

- **Merge và Deploy là hai cổng riêng.** Hệ thống này chỉ chịu trách nhiệm tới merge vào nhánh được chỉ định; deploy do pipeline khác và có phê duyệt riêng.
- Tránh approval fatigue: báo cáo cho người duyệt phải **ngắn và có cấu trúc**: (1) tóm tắt thay đổi và UAC đã đáp ứng, (2) diff đã chú thích, nổi bật các thay đổi dependency, CI, quyền, migration, (3) kết quả test và scanner, kèm finding bị suppress, (4) các giả định agent đã đưa ra, (5) rủi ro còn lại.
- Có thể T0/T1 dùng bản rút gọn, nhưng không bỏ bước này.

## 10. Audit, Độ Bền và Quyền Riêng Tư

### 10.1 Audit trail

- Mỗi sự kiện chuyển trạng thái ghi JSON Lines; **mỗi dòng chứa hash của dòng trước** (chuỗi băm), ghi vào kho chỉ-append **nằm ngoài vùng agent có quyền ghi**.
- Trường chính: `timestamp`, `task_id`, `from_state`, `to_state`, `trigger`, `git_commit_hash`, `round`, `open_blockers` (danh sách `issue_id`), `tokens`, `evidence_tool`, `rule_id`, `prev_hash`.
- Che (redact) secret và dữ liệu cá nhân trước khi ghi.

### 10.2 Độ bền vận hành

- Trạng thái task nằm trong kho bền vững; Orchestrator crash thì khôi phục từ trạng thái cuối, các bước phải **idempotent**.
- Mỗi trạng thái có timeout riêng; lỗi công cụ hoặc LLM có retry giới hạn rồi `ESCALATE_TO_USER`.
- Nhiều task chạy song song dùng worktree riêng và khóa ở cấp nhánh đích khi merge.

### 10.3 Quyền riêng tư

- Quy định rõ phần mã nào được gửi tới LLM; quét secret trước khi gửi.
- Kiểm tra điều khoản lưu trữ và huấn luyện của nhà cung cấp mô hình.

## 11. Đánh Giá Hệ Thống (Offline Evaluation)

Benchmark là **quy trình đánh giá offline**, chạy sau mỗi lần đổi prompt, mô hình hoặc quy tắc, không phải một module lúc vận hành.

**Tập tác vụ:**

- Một tập con kiểu SWE-bench **cộng với tác vụ riêng** lấy từ repo của bạn (SWE-bench công khai có nguy cơ đã lọt vào dữ liệu huấn luyện, làm số liệu đẹp quá mức).
- Tối thiểu 50 tác vụ, **mỗi tác vụ chạy lặp ≥ 3 lần** (kết quả LLM không tất định), báo cáo khoảng tin cậy.

**Các nhánh so sánh (arms):**

- A: single agent + công cụ.
- B: A + hard gates + HITL (T1).
- C: full multi-agent (T2).
- Ablation: C bỏ lần lượt từng vai (Researcher, Tech Lead, QA) để biết vai nào thực sự có ích.

**Chỉ số:**

- Tỉ lệ giải quyết đúng (test ẩn không đưa cho agent), chi phí token và thời gian trên mỗi task giải quyết được, tỉ lệ escalate, thời gian người duyệt, tỉ lệ cảnh báo giả của gate.
- **Bảo mật bằng bộ test tấn công đã biết trước** thay cho mục tiêu "0%": tỉ lệ bắt được lỗ hổng cấy sẵn, tỉ lệ chặn được package giả/typosquat cấy sẵn, tỉ lệ tấn công thành công của prompt injection cấy trong README/comment.

**Chỉ số quy trình bổ sung:** tỉ lệ test bị Red check từ chối hoặc loại vì vô nghĩa, số vi phạm contract bắt được bởi harness (so với số lọt tới người duyệt), số lần `PLAN_DEVIATION` và `STALE_REVALIDATION` mỗi task, tỉ lệ build sandbox image thất bại.

**Quy tắc quyết định:** một vai hoặc tầng chỉ được giữ nếu cải thiện ít nhất một chỉ số ở trên vượt một ngưỡng đã định trước, với chi phí chấp nhận được.

## 12. Lộ Trình Triển Khai

1. **Mốc 1:** Orchestrator MCP server (guard diff, builder và sandbox image bất biến, sandbox runner, SAST, vetting dependency, proxy web, audit chain, `collect_env_profile`), T1 (single agent + công cụ), ma trận quyền phía server, HITL, bộ đánh giá offline.
2. **Mốc 2:** UAC do User xác nhận, contract máy đọc được trong `contracts/`, `CONTRACT_SKELETON`, Red check có phân loại, harness `CONTRACT_COMPLIANCE`, mock sinh từ contract, integration test không mock.
3. **Mốc 3:** Researcher và Tech Lead gatekeeper (chỉ giữ nếu đo được lợi ích).
4. **Mốc 4:** state machine T2 đầy đủ, ngân sách tổng, fail-fast, băm theo symbol, `PLAN_DEVIATION` và re-validation theo diff.

## 13. Rủi Ro Còn Lại (Đã Biết)

- Prompt injection chưa thể loại bỏ hoàn toàn; hệ thống chỉ giới hạn thiệt hại.
- SAST không phát hiện lỗi logic nghiệp vụ hoặc phân quyền.
- LSP không bao quát hết hành vi động.
- Hai LLM cùng họ có thể mắc cùng một sai lầm; nên dùng mô hình khác nhau cho vai review và cho phép Tech Lead tra cứu độc lập qua proxy (mục 3.4).
- Người duyệt vẫn có thể bấm đồng ý qua loa nếu báo cáo kém chất lượng.
- Nếu host không tắt được shell/web thô cho từng vai, agent có thể đi vòng qua MCP server; khi đó rủi ro chỉ giảm nhờ sandbox, quyền hệ thống file và duyệt của người.
- Rò rỉ từng mảnh qua nhiều truy vấn proxy hợp lệ chỉ được giảm, không loại bỏ.
- Environment Fact Sheet có thể thiếu hoặc lỗi thời; giả định của Researcher phải được Tech Lead kiểm tra lại.
- Red check không chứng minh test đúng nghiệp vụ; schema và harness chỉ bảo đảm hình dạng dữ liệu, không bảo đảm ngữ nghĩa.
- Package cần biên dịch hoặc addon native phụ thuộc vào duyệt của người; builder image có công cụ biên dịch là bề mặt tấn công cần cô lập chặt.
- Băm theo symbol phụ thuộc vào chất lượng phân tích tĩnh (LSP); phụ thuộc động có thể bị bỏ sót.
