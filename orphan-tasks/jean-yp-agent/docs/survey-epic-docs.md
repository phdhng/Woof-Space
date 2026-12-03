# Khảo sát gộp yp-agent vào J.E.A.N — mảng epic + docs

Nguồn yp-agent đọc ở `origin/main` (`c34e61f`) của `Backend/yp-agent`. Nguồn J.E.A.N đọc ở working tree `Woof-space/.agents`.
Cách người dùng đang làm epic lấy từ `Woof-space/epics/*/docs/` và tài liệu epic trên You-ra (đọc bằng MCP, chỉ đọc).
Viết tắt: **YP** = yp-agent, **JN** = J.E.A.N. Quyết định §7 của `survey-review.md` và `survey-task-pr.md` coi là đã chốt.

## 0. Người dùng đang làm epic thế nào

- **Thư mục epic gom nhiều doc task**, không có chuỗi doc của YP. `collect-errors/docs/` có 2 doc task (`task-1770-…`,
  `task-error-tracking-youra.md`); `security/`, `auto-enroll-…/` mỗi epic 1 doc task; `listening-builder-bug/docs/` có
  `research.md`, `api.md`, 1 doc task, `ai-bot-guide.md`, script trong `you-ra/`; `db-health-check/` là doc phân tích. Không
  epic nào có `requirement.md`, `plan/us-<n>.md`, `task.md`, `progress.md`, `checkpoints/`, `decisions.md`, `sources.md`.
- **Doc cho team nằm trên You-ra**, theo cây Epic Document do người dùng tạo: Requirement, Technical Design, API Design,
  Test Plan, Release Plan (cha `b07bbba4…`). Doc task chỉ để link (`task-1770` dòng 4).
- **TD viết trước code để đem họp, cập nhật theo hiện trạng sau code.** TD của YP-1770 có mục "Câu hỏi mở (đưa ra họp)";
  Nhật ký `task-1770` ngày 25/11 và 30/11 ghi "cập nhật technical design trên You-ra theo hiện trạng", "viết API design và
  release plan trên You-ra cho cả YP-1770 và YP-1557". Doc You-ra để `collab_mode`, version 14 — người khác cũng sửa.
- **Khung TD người dùng dùng** khác khung team của YP: Tổng quan (Bối cảnh, Mục tiêu, Phân công, Ngoài phạm vi, Hiện
  trạng…) → Architecture (Approach, Data Model, Sequence) → Changes (BE/FE) → Risks & Mitigations → Migration & Rollback →
  Câu hỏi mở → "Cần <người> sửa".
- **`research.md` đã theo đúng kiểu `researching-codebase`** của YP (snapshot commit, `file:line`, "Kết nối / quan sát
  (không phải đề xuất)", Gaps). **`api.md` local theo kiểu Postman** (`{{agents_url}}`, `--location`, `--data-raw`), không
  theo mẫu YP.

Kết luận: chỗ JN thiếu thật là **viết và cập nhật doc team trên You-ra** (TD, API Design, Release Plan) gắn với luồng task.
Chuỗi điều phối epic của YP (route, 4 checkpoint, plan theo US, task.md, execution notes) không khớp cách làm hiện tại.

## 1. Đối chiếu thành phần

| # | Thành phần YP | JN tương ứng | Đề xuất | Ghi chú |
|---|---|---|---|---|
| 1 | `skills/running-epic` (12 bước, CP1–CP4) | Không; `running-task` chạy từng task trong `epics/<slug>/` | Không cần (Q1, M1) | Epic của người dùng là chuỗi task chạy riêng; không có US/CP. Lấy được: "Kết luận + Bạn cần làm" ở đầu khi xin duyệt (đã có trong "Viết cho người đọc") |
| 2 | `skills/planning-epic` | Không | Không cần (Q2) | Fan-out plan theo US cho epic nhiều US |
| 3 | `skills/writing-implementation-plan` | `running-task` bước 3 (Plan) | Gộp vài nguyên tắc (Q2) | Lấy: đọc trọn hàm (cả early return) trước khi bỏ dùng lại; kiểm khớp cấu trúc chứ không khớp tên; tên bảng/route trùng là điểm dừng; edge case liệt kê có tên; "không ảnh hưởng FE" ghi rõ; phễu 5 lọc trước khi thành câu hỏi (Step 7) |
| 4 | `skills/breaking-down-tasks`, `writing-task-breakdown` | `create-task` (tạo từng task You-ra) | Không cần (Q2) | `task.md` với Task 0, `Checkout from`; người dùng tạo task trên You-ra theo `create-task` |
| 5 | `skills/writing-execution-notes` | Không (plan trong doc task) | Không cần | Phần so Figma đã vào `running-task` bước 6 (Q5 task-pr) |
| 6 | `skills/writing-requirements` | Không | Cần hỏi (Q3, M6) | BA checklist 10 mục + bảng giả định đáng lấy nếu người dùng viết Requirement; chưa thấy người dùng viết (chưa đọc nội dung doc Requirement trên You-ra) |
| 7 | `skills/writing-technical-design` + `shared/technical-design.md` | Không | **Thêm mới** trong skill doc epic (Q4, M1, M3) | Chỗ đáng thêm nhất. Lấy: nguyên tắc viết (mỗi thông tin 1 chỗ, chỉ trạng thái cuối, không code trong thân, ô bảng ngắn, độ dài mục tiêu), mục Màn hình ↔ API khi có FE, checklist §5. Không lấy: điều kiện "plan từng US đã duyệt", status frontmatter, mục "Thay đổi" (M5) |
| 8 | `shared/technical-design-lite.md` | Không | Cần hỏi (Q5) | Chưa thấy bản lite trong cây doc You-ra của người dùng |
| 9 | `skills/reviewing-technical-design` | `reviewing-pr` (chỉ code) | Thêm mới, ưu tiên thấp (Q6) | Phản biện TD trước họp, 4 mức trùng thang đã chốt (M4 review); report vào `reviews/` của epic (M8 review) |
| 10 | `skills/writing-api-docs` + `api-doc-reviewer-agent` | Không; `api.md` local người dùng tự đặt kiểu | Gộp vào skill doc epic phần API Design (Q7, M4) | Lấy: draft/verified, kiểm dùng lại, field thừa, raw vs tính sẵn, 1 giá trị 1 chủ, lỗi theo nhánh thật. Không thêm agent |
| 11 | `skills/writing-release-plan` (phần epic) | `running-task` mục "Release" (Q4 task-pr đã chốt) | Gộp vào skill doc epic phần Release Plan | Lấy checklist 10 mục (Step 2b), rollback từng bước rủi ro, PIC để trống khi chưa được giao. Doc task "Release" là nguồn |
| 12 | `skills/logging-progress` | Mục "Nhật ký" của doc task | Không cần (Q9) | Nhật ký JN đã thay; `progress.md` cấp epic không có chỗ dùng khi epic là tập doc task |
| 13 | `skills/running-epic-retro` | `running-retro` (nhận cả epic) | Không cần (Q10) | JN đã có số liệu kèm nguồn, đề xuất qua `incorporating-feedback`; nhật ký quyết định đã chốt bỏ |
| 14 | `skills/researching-codebase` + `research-agent` | Agent `Explore`; `investigating-bug` ghi `research.md` | Gộp định dạng, không thêm skill (Q8) | Người dùng đã dùng đúng định dạng này; ghi 4 dòng định dạng vào `running-task` bước 2 khi cần ghi research |
| 15 | `skills/writing-app-context` | `contexts/youpass/` chép từ YP, chưa có cách ghi repo mới | Thêm mới bản nhỏ (Q11, M7) | `contexts/youpass/` thiếu `you-ra`, `you-ra-api` — 2 repo người dùng vừa làm |
| 16 | `skills/managing-youra-tasks` (phần doc epic) | MCP `you-ra` (`get_document`, `update_document_*`, `create_document`) | Gộp phần sync doc vào skill doc epic (Q12) | Lấy: giữ `rev`, sửa bằng `base_rev`, lệch rev là điểm dừng; map file → doc con. Không lấy: `youra.py`, tạo STORY/SUB_TASK, `youra-map.json` |
| 17 | `agents/plan-feasibility-agent`, `plan-reviewer-agent`, `design-consistency-agent` | Không | Không cần | Phụ thuộc `plan/us-<n>.md`. Ý "đọc code thật để bắt tường chắn" đã có ở `reviewing-pr` + `review-finding-verifier` |
| 18 | `shared/checkpoint-summary.md` | "Viết cho người đọc" (`rules/core.md`) | Không cần | Chỉ phục vụ 4 checkpoint |

## 2. Khác biệt quy trình chính

| Khía cạnh | YP | JN / người dùng | Ghi chú |
|---|---|---|---|
| Đơn vị điều phối | Epic: route → research → requirement → plan/US → TD → API → task.md → subtask → CP3 → release → retro | Task: `running-task` 8 bước; epic là thư mục gom các doc task | Q1 |
| Nguồn của doc team | File local `docs/*.md`, đẩy lên You-ra sau CP2/CP3 | Viết thẳng trên You-ra, nhiều người cùng sửa | M2 |
| Thời điểm TD | Bắt buộc trước code, không viết TD sau code | Trước code để họp, rồi cập nhật theo hiện trạng sau code | M1 |
| Duyệt | 4 checkpoint, `status: approved` chỉ khi đồng ý rõ, giả định im lặng = chấp nhận | Duyệt plan từng task; câu hỏi mở có mức Chắc/Khá/Đoán | M6 |
| Khung TD | 11 mục cố định + Màn hình ↔ API | Tổng quan / Architecture / Changes / Risks / Migration / Câu hỏi mở | M3 |
| API doc | `curl -X … -H`, `{{host}}{{base_url}}`, bảng field, Status draft/verified | curl Postman (memory), biến `{{…}}` | M4 |
| Ghi tiến độ | `progress.md` + Metrics, `decisions.md` | Nhật ký trong doc task | Đã chốt Q1 task-pr |
| Agent soát doc | 4 agent (feasibility, plan reviewer, design consistency, API) | Không có agent soát doc | Q7 |

## 3. Phụ thuộc hạ tầng hub và tương ứng ở Woof-space

| Thứ YP dùng | YP | Tương ứng Woof-space / JN | Đề xuất |
|---|---|---|---|
| Thư mục epic | `<hub>/epics/<slug>/docs/` + `apps/` worktree + `reviews/` | `epics/<slug>/docs/`, `repos/` symlink, `reviews/` khi có report | Giữ JN (`rules/core.md`) |
| `docs/sources.md` (app, nhánh, Route, Mức review) | Bắt buộc | "Tiến độ" trong từng doc task | Không cần |
| `docs/decisions.md`, `docs/checkpoints/` | Bắt buộc | Không (đã chốt bỏ nhật ký quyết định) | Không cần |
| `youra-map.json`, `youra.py`, token file | Sync doc + task | MCP `you-ra`; id doc lấy từ link trong doc task | Ghi link doc You-ra ở đầu doc task |
| Rule A (hỏi), B (đổi upstream mở lại bước), C (an toàn), D (contexts), H (logging), I (nhánh), J (mức review) | Trỏ từ mọi skill | A: `core.md`; C: rải ở `testing-api`; D: `contexts/youpass/`; H: `security-rules.md` LOG; I: `git-workflow.md`; B, J: không có | Để mảng Rule nền |
| `hub_rules.py`, `.claude/rules/yp-agent-apps/` | Sinh rule theo path sau khi thêm context | Không; `rule-sources.md` §1–2 chọn file context | Không cần (M7) |
| Codex handoff | Tuỳ chọn ở TD, API, release | Đã chốt không dùng | Bỏ |
| Figma MCP | `writing-execution-notes` | `running-task` bước 6, `ui-design` | Đã gộp |

## 4. Mâu thuẫn cần chốt

**M1 — TD sau khi đã code**
- YP: `writing-technical-design` Scope: TD bắt buộc trước code; chạy trên code đã xong để "ghi lại cái đã làm" là điểm dừng;
  `running-epic` "Steps that are never skipped".
- JN / người dùng: TD có trước code (mục "Câu hỏi mở (đưa ra họp)"), sau code cập nhật theo hiện trạng (Nhật ký `task-1770`
  25/11, 30/11); API Design và Release Plan viết sau khi merge staging.
- Ảnh hưởng: chép nguyên khiến assistant từ chối việc người dùng làm thường xuyên.
- Lựa chọn: (a) 2 chế độ: bản trước họp và cập nhật theo hiện trạng sau code (đối chiếu diff thật, đánh dấu chỗ khác bản
  họp vào Câu hỏi mở/Risks thay vì ghi lịch sử); (b) theo YP, chặn TD sau code; (c) chỉ chế độ cập nhật.
- ★ (a) — khớp cách người dùng đang làm mà vẫn giữ ý "TD trước code để còn phản biện được".

**M2 — Nguồn của doc team: local hay You-ra**
- YP: `running-epic` Step 6 + `managing-youra-tasks`: file local là nguồn, đẩy lên You-ra sau checkpoint, lệch `rev` thì
  merge vào file local.
- JN / người dùng: doc ở You-ra, `collab_mode`, người khác cùng sửa; local chỉ có doc task; memory "Dọn các file tự sinh ra
  để test".
- Ảnh hưởng: giữ bản local làm nguồn sẽ có 2 bản lệch nhau và ghi đè phần người khác sửa trên You-ra.
- Lựa chọn: (a) You-ra là nguồn: đọc `rev` trước, soạn nháp trong scratchpad, cập nhật bằng `base_rev`, xoá nháp; (b) theo
  YP, local là nguồn; (c) giữ cả 2, local làm bản lưu.
- ★ (a) — đúng nơi người dùng và team đang đọc, tránh ghi đè người khác.

**M3 — Khung TD**
- YP: `shared/technical-design.md` §3: 11 mục cố định, có Màn hình ↔ API, Requirements, Tasking, Contract API.
- Người dùng: khung của TD YP-1770 (xem §0), có Hiện trạng, Phân công, "Cần <người> sửa".
- Ảnh hưởng: áp khung YP sẽ viết lại cấu trúc doc mà người dùng và team đang quen trên You-ra.
- Lựa chọn: (a) theo khung team YP; (b) giữ khung người dùng, lấy nguyên tắc viết §2 và checklist §5 (mục Màn hình ↔ API
  thêm khi epic có FE); (c) hỏi mỗi epic.
- ★ (b) — mức Khá: khung YP rút từ TD của người khác; nguyên tắc và checklist mới là phần dùng được ở mọi khung.

**M4 — Định dạng curl trong API doc**
- YP: `writing-api-docs` Output template: `curl -X <METHOD> "{{host}}{{base_url}}/…" -H … -d`.
- JN: memory "Khi đưa curl cho người dùng, luôn viết ở dạng import được vào Postman"; `listening-builder-bug/docs/api.md`.
- Lựa chọn: (a) curl Postman (`--location`, `--header`, `--data-raw`, biến `{{…}}`); (b) theo YP.
- ★ (a) — memory nói rõ, và FE/QC cũng import vào Postman.

**M5 — Lịch sử thay đổi trong doc**
- YP: `technical-design.md` §3 có mục "Thay đổi" (tuỳ chọn) cuối TD; `checkpoint-summary.md` đổi thì tạo file `-v2`.
- JN: memory "Khi sửa/chốt lại nội dung docs, không ghi chú đã sửa gì/chốt gì vào doc" và mục áp cho mọi artifact.
- Lựa chọn: (a) bỏ mục "Thay đổi", dựa vào version của You-ra; (b) giữ mục tuỳ chọn.
- ★ (a) — You-ra đã lưu version (TD YP-1770 đang version 14).

**M6 — Giả định im lặng là chấp nhận**
- YP: `writing-requirements` Step 4 và `writing-implementation-plan` §2.3: dòng giả định không ai sửa ở checkpoint coi như
  được chấp nhận.
- JN: `core.md` "Luôn hỏi lại khi chưa rõ", motto "Đồng hành, không đi thay".
- Lựa chọn: (a) giữ bảng giả định nhưng chỉ chốt khi người dùng trả lời rõ (được "đồng ý cả bảng"); (b) theo YP.
- ★ (a) — giữ được lợi ích ít câu hỏi mà không tự quyết thay người dùng.

**M7 — Ghi context repo mới vào đâu**
- YP: `writing-app-context` Step 6: ghi vào `contexts/<repo>/` của yp-agent qua PR, chạy `hub_rules.py`.
- JN: M2 review đã chốt: quy ước mới ghi vào bản JN `contexts/youpass/`; đoạn tự thêm đánh dấu `<!-- J.E.A.N -->`.
- Lựa chọn: (a) ghi vào `contexts/<org>/<repo>/` của JN, repo mới tạo thư mục mới; (b) mở PR vào yp-agent.
- ★ (a) — đúng quyết định đã chốt; đẩy ngược lên yp-agent là việc riêng khi người dùng muốn.

## 5. Câu hỏi khác

- **Q1** — Thêm `running-epic` không? ★ Không — epic của người dùng là thư mục gom doc task, mỗi task chạy `running-task`;
  chỉ thêm 1 dòng vào `running-task` "Trước khi bắt đầu" mục 2: task thuộc epic thì đọc doc team trên You-ra (link ở đầu doc
  task) ở bước 2.
- **Q2** — Lấy chuỗi plan/task của YP (`planning-epic`, `writing-implementation-plan`, `breaking-down-tasks`,
  `writing-task-breakdown`, `writing-execution-notes`, 3 agent soát plan)? ★ Không thêm skill/agent; gộp 6 nguyên tắc của #3
  (§1) vào `running-task` bước 3.
- **Q3** — Có cần `writing-requirements` (BA checklist, bảng giả định)? ★ Chưa thêm; mức Đoán — chưa thấy người dùng viết
  Requirement. Nếu có thì làm 1 phần của skill doc epic (Q4), theo M6.
- **Q4** — Thêm 1 skill doc epic (tên đề xuất `writing-epic-docs`) gồm TD, API Design, Release Plan, đọc/ghi trên You-ra qua
  MCP? ★ Có — đây là việc người dùng làm ở cuối mỗi task epic (Nhật ký `task-1770`) mà JN chưa có quy trình; 3 file con cho
  tiêu chí từng loại doc.
- **Q5** — Bản lite của TD? ★ Không mặc định, chỉ viết khi người dùng nhờ — cây Epic Document của người dùng không có doc lite.
- **Q6** — Phản biện TD (`reviewing-technical-design`)? ★ Có, làm chế độ `phản biện` trong skill doc epic, ưu tiên thấp;
  mức Đoán — chưa thấy người dùng phản biện TD của người khác.
- **Q7** — Thêm `api-doc-reviewer-agent`? ★ Không; 6 check của agent thành checklist tự soát phần API Design.
- **Q8** — Thêm `researching-codebase` + `research-agent`? ★ Không; `Explore` đã làm việc này, chỉ ghi định dạng
  `research.md` (snapshot commit, `file:line`, quan sát không đề xuất, Gaps) vào `running-task` bước 2.
- **Q9** — `logging-progress` / `progress.md` cấp epic? ★ Không — Nhật ký doc task đủ; đã chốt không nhật ký quyết định riêng.
- **Q10** — `running-epic-retro`? ★ Không — `running-retro` đã nhận epic; số liệu kèm nguồn đã có.
- **Q11** — Thêm `writing-app-context` bản JN cho repo chưa có trong `contexts/youpass/` (vd `you-ra`, `you-ra-api`)? ★ Có,
  skill nhỏ: đọc code thật, điền `app-structure.md` + `app-conventions.md` theo mẫu của repo đã có, theo M7.
- **Q12** — Phần You-ra của `managing-youra-tasks` cho epic? ★ Chỉ lấy luật sửa doc theo `rev`/`base_rev` và bảng map file →
  doc con; không tạo STORY/SUB_TASK hàng loạt; comment báo thay đổi lên epic chỉ khi người dùng đồng ý.
- **Q13** — Danh sách đồng bộ (`syncing-other-agents/yp-agent/sources.md`)? ★ Theo dõi `shared/technical-design.md`,
  `skills/writing-technical-design`, `skills/writing-api-docs`, `agents/api-doc-reviewer-agent.md`,
  `skills/writing-release-plan` (Step 2b), `skills/reviewing-technical-design`, `skills/writing-app-context`,
  `skills/writing-implementation-plan` (Step 1, 3, 7); thêm vào "Quyết định giữ" lựa chọn của M1–M7.

## 6. Cấu trúc file JN sau khi gộp mảng này (đề xuất)

- Thêm `skills/writing-epic-docs/SKILL.md` — viết/cập nhật TD, API Design, Release Plan trên You-ra; 2 chế độ TD (trước họp,
  cập nhật theo hiện trạng — M1); đọc `rev`, nháp trong scratchpad, ghi `base_rev`, xoá nháp (M2); chế độ `phản biện` (Q6).
  - `technical-design.md` — khung người dùng + nguyên tắc viết + checklist (M3, M5).
  - `api-design.md` — mẫu entry draft/verified, curl Postman (M4), 6 check (Q7).
  - `release-plan.md` — checklist 10 mục, rollback, PIC.
- Thêm `skills/writing-app-context/SKILL.md` — ghi `contexts/<org>/<repo>/` của JN (Q11, M7).
- Sửa `skills/running-task/SKILL.md` — bước 2: đọc doc team trên You-ra khi task thuộc epic, định dạng `research.md` (Q1,
  Q8); bước 3: 6 nguyên tắc plan (Q2); bước 8 / Handoff: "Tiếp theo" `writing-epic-docs` khi task thuộc epic có doc You-ra.
- Sửa `skills/README.md` — bản đồ luồng thêm 2 skill mới, Handoff 2 đầu.
- Sửa `skills/syncing-other-agents/yp-agent/sources.md` — file theo dõi + "Quyết định giữ" (Q13).
- Không thêm agent; không thêm `running-epic`, `planning-epic`, `breaking-down-tasks`, `logging-progress`,
  `running-epic-retro`, `researching-codebase`.

## 7. Quyết định của người dùng

| # | Quyết định |
|---|---|
| M1 | (a) TD có 2 chế độ: bản trước họp và bản cập nhật theo hiện trạng sau khi code |
| M2 | (a) You-ra là gốc của doc team: đọc `rev`, nháp ở scratchpad, ghi bằng `base_rev`, xoá nháp. `epics/<slug>/docs/` ở Woof-space giữ thông tin khác của epic/task (doc task, file tổng của epic, report, ghi chú) |
| M3 | (b) Giữ khung TD người dùng đang dùng, lấy nguyên tắc viết và danh sách kiểm của team; epic có FE thì thêm mục Màn hình ↔ API |
| M4 | (a) curl trong API Design viết dạng import được vào Postman |
| M5 | (a) Không mục "Thay đổi" hay file `-v2`; lịch sử dựa vào phiên bản của You-ra |
| M6 | (a) Giữ bảng giả định, chỉ chốt khi người dùng trả lời rõ |
| M7 | (a) Quy ước repo mới ghi vào `contexts/<org>/<repo>/` của J.E.A.N |
| Q1 | Thêm `running-epic` bản gọn: file tổng `epics/<slug>/docs/epic.md` (link doc You-ra, bảng task, thứ tự, quyết định và câu hỏi chung) và 5 bước: TD trước họp → chia task (`create-task`) → từng task qua `running-task` → API Design, Release Plan, TD theo hiện trạng → retro nếu muốn. Không checkpoint, không cờ `status:`, không doc trung gian cho agent. Task lẻ thuộc epic: `running-task` bước 2 đọc `epic.md` và doc team trên You-ra |
| Q2 | Không thêm skill/agent; 6 nguyên tắc lập plan vào `running-task` bước 3 |
| Q3 | Chưa có chế độ viết Requirement. `writing-epic-docs` dùng checklist Requirement để đọc Requirement trước khi viết TD; mục thiếu thành câu hỏi cho PO kèm giả định Chắc/Khá/Đoán |
| Q4 | Thêm skill `writing-epic-docs` (TD, API Design, Release Plan trên You-ra qua MCP) |
| Q5 | TD rút gọn chỉ viết khi người dùng nhờ |
| Q6 | Chế độ `phản biện` trong `writing-epic-docs` |
| Q7 | Không thêm agent soát API; 6 điểm kiểm thành checklist tự soát |
| Q8 | Dùng `Explore`; định dạng `research.md` ghi vào `running-task` bước 2 |
| Q9 | Không `logging-progress` |
| Q10 | Không retro riêng cho epic; dùng `running-retro` |
| Q11 | Thêm `writing-app-context` bản nhỏ |
| Q12 | Chỉ lấy cách sửa doc kèm `base_rev` và bảng map loại doc → doc con của Epic Document; không tạo task hàng loạt; comment lên epic chỉ khi người dùng đồng ý |
| Q13 | `sources.md` theo dõi thêm các file nguồn của mảng này; M1–M7 vào "Quyết định giữ" |
