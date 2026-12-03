# Khảo sát gộp yp-agent vào J.E.A.N — mảng task/PR

Nguồn yp-agent đọc ở `origin/main` (`c34e61f`) của `Backend/yp-agent`. Nguồn J.E.A.N đọc trực tiếp ở `Woof-space/.agents`
và `Woof-space/test-env/`. Viết tắt: **YP** = yp-agent, **JN** = J.E.A.N. Các quyết định ở `survey-review.md` §7 coi là đã
chốt, ở đây chỉ áp dụng.

## 1. Đối chiếu thành phần

| # | Thành phần YP | Thành phần JN tương ứng | Đề xuất | Ghi chú |
|---|---|---|---|---|
| 1 | `skills/running-task/SKILL.md` (8 bước có cổng) | `skills/running-task/SKILL.md` (7 bước có cổng) | Gộp có chọn lọc (M2, M5, Q1, Q3, Q4) | Cùng mô hình nhạc trưởng, checklist trong doc task, cổng cần bằng chứng. YP có mà JN thiếu: bước "Route" đề xuất lộ trình kèm mức Chắc/Khá/Đoán (Before starting); test staging luôn do người quyết; luật cứng "cần release plan" (scope 5); quyền cập nhật status You-ra hỏi 1 lần (scope 6); vòng lặp "sửa sau self-review → review lại" (Loops); mẫu báo sau từng bước. YP có mà JN không lấy: bước 2 tạo worktree + nhánh, bước 5–6 mở PR, bước 8 dọn worktree, step 3 bằng Codex (Q2 đã chốt không dùng). JN có mà YP không: bước plan có duyệt, đối chiếu phạm vi với mô tả task, base SHA + loại file dở của việc khác, snapshot cho retro, Nhật ký, `capturing-memory` |
| 2 | `skills/handling-quick-task/SKILL.md` (bug/việc nhỏ) | `go-backend` (chạy lẻ) + `running-task` bước 4 | Gộp phần self-check vào `go-backend`, không thêm skill | YP bước 3 test-first ngược memory (M1). Lấy: bước 4 self-check (diff chỉ trong vấn đề, sửa gốc chứ không triệu chứng, grep cùng lỗi ở chỗ khác, đi từng `CONV-n`, so "Mẫu chuẩn"); "không tái hiện được là điểm dừng"; hotfix là diff nhỏ nhất, refactor để Follow-ups. Rule F khi code: theo JN (M1 review đã chốt) |
| 3 | `skills/implementing-task/SKILL.md` (subtask epic) | `running-task` bước 4, agent `backend`/`ui-design` | Gộp phần chung; phần epic để mảng epic | Phần chung giống #2 (đọc đủ spec, self-check theo checklist, `CONV-n`, "Mẫu chuẩn", không lấy code nhánh chưa merge làm mẫu). Phần riêng: bước 4 so UI với Figma bằng ảnh chụp (Q5). Đọc `task.md`/`plan/us-<n>.md`/execution notes là epic |
| 4 | `skills/writing-execution-notes/SKILL.md` | Không có (plan nằm trong doc task) | Không cần ở mảng này | Toàn bộ dựa trên `task.md`, `plan/us-<n>.md` của epic; phần Figma grounding đi theo Q5. Để mảng epic quyết |
| 5 | `skills/opening-pr/SKILL.md` | Không có; memory "Không đề xuất commit/push", "Mô tả PR chỉ tóm tắt thay đổi", "Merge vào staging…" | Không thêm skill; lấy vài cổng vào `rules/git-workflow.md` (M2, M3, M4) | Cổng YP đáng lấy khi người dùng nhờ mở PR: base sạch (không có commit chỉ có trên staging, Step 2 gate 2), nhánh mới so với base, self-review `resolved` mới hơn commit cuối (gate 5). Không lấy: mẫu mô tả có How tested/Self-review/Release notes, worktree `-into-staging`, hook `gh pr create` |
| 6 | `skills/managing-youra-tasks/SKILL.md` + `youra.py` | MCP `you-ra` (`create-task`, `running-task` bước 1 dùng `get_task`) | Không chép script; lấy bảng status (Q3) | REST + token file → MCP (đã quyết). Phần đồng bộ doc, tạo STORY/SUB_TASK từ `task.md`, `youra-map.json` là epic. Lấy được: chỉ agent đặt 3 status (`In progress`, `Stg code review`, `Prod code review`), còn lại của người; danh sách ghi được duyệt 1 lần |
| 7 | `skills/testing-api/SKILL.md` + `staging.md` | `skills/testing-api/SKILL.md` + `staging.md` | Giữ JN, đưa vào danh sách đồng bộ (Q8) | JN đã chép và chỉnh: config theo môi trường thay vì theo app (`test-env/<local\|staging>.md`), token staging dùng chung mọi service, ký JWT cho role thiếu tài khoản, curl dạng Postman, tự đọc lại file seed thay cho hook. YP còn: "local DB chưa sẵn sàng là điểm dừng", seed local qua `syncing-local-test-db` — không khớp workspace (M7) |
| 8 | `skills/syncing-local-test-db/SKILL.md` + template | Không có | Không cần (M7) | `test-env/local.md`: app-api local trỏ DB staging dùng chung, không có container DB local |
| 9 | `skills/writing-release-plan/SKILL.md` (phần task lẻ) | Không có | Cần hỏi (Q4) | Luật khi nào cần + checklist 10 mục (Step 2b) + rollback từng bước rủi ro. Bản đầy đủ là đầu ra CP4 của epic |
| 10 | `skills/investigating-incident/SKILL.md` | `investigating-bug` + `analyzing-system-issue` | Gộp vài điểm vào `investigating-bug` (Q6) | JN đã có: chỉ đọc, giả thuyết có bằng chứng, script chẩn đoán lưu cạnh doc, hướng sửa cho người chọn, chuyển `running-task`. YP thêm: bước timeline (deploy, migration, config quanh thời điểm lỗi đầu), ghi rõ timezone mọi mốc giờ, kiểm ít nhất 2 giả thuyết đầu, kết luận "chưa rõ" là kết quả hợp lệ |
| 11 | `rules/09-git-workflow.md` (I) | `rules/git-workflow.md`, memory feedback | Gộp phần không mâu thuẫn; mâu thuẫn ở M2, M3, M6 | Lấy: 1 task 1 nhánh 1 PR, FE/BE tách nhánh; tạo nhánh từ `main` (hotfix: tag production người dùng chỉ định); không bao giờ tạo nhánh từ `staging` hay merge `staging` vào nhánh task. Không lấy: `-into-staging`, "phải có self-review trước PR" dạng cổng PR (đã chốt M5 review) |
| 12 | `shared/test-first.md` | `rules/testing.md`, memory "Không tự thêm file test tự động" | Gộp phần không mâu thuẫn (M1) | Lấy: chạy baseline trước khi sửa để tách lỗi có sẵn; kiểm bằng chạy chứ không bằng đọc; không bao giờ nới test cho xanh (JN đã có ở `running-task` bước 6) |
| 13 | `shared/asking-for-decisions.md` | `rules/core.md` "Luôn hỏi lại khi chưa rõ", preferences "Muốn hiểu cụ thể 1 pattern…" | Cần hỏi (Q1) | Mẫu 7 dòng, mức đề xuất Chắc/Khá/Đoán kèm căn cứ, nhật ký quyết định (`## Quyết định`, cột "Khác đề xuất?"). JN đã có Nhật ký "làm lại: người dùng sửa/bác gì" phục vụ `running-retro` — trùng mục đích với nhật ký quyết định |
| 14 | `shared/writing-style.md` | Không có (chỉ Personality ở `core.md`) | Cần hỏi (Q2) | 9 quy tắc viết cho người đọc. M3 review đã chốt văn phong report theo YP — phần đó đã có trong `reviewing-pr` |
| 15 | `shared/codex-handoff.md` | Không có | Không cần | Q2 review đã chốt không dùng Codex |
| 16 | `skills/bootstrapping-workspace` (được `running-task`, `handling-quick-task` gọi) | `rules/core.md` "Thư mục làm việc trong workspace hub" | Không cần | Ngoài phạm vi mảng này; JN tạo `docs/`, `repos/` (symlink), `reviews/` khi cần, không worktree |

## 2. Khác biệt quy trình chính

| Khía cạnh | YP | JN | Ghi chú |
|---|---|---|---|
| Kết thúc 1 task | PR vào `main` đã mở + release plan + cập nhật You-ra (bước 6–8) | Doc task cập nhật, file tạm dọn, `git status` sạch (bước 7); người dùng tự commit/push/PR | M2 |
| Kiểm chứng | Test-first: viết test đỏ → sửa → xanh, cộng `testing-api` local | Build/lint + gọi thật API (local/staging theo plan) + thử trình duyệt; không thêm file test | M1 |
| Duyệt trước khi code | "Route": loại, độ lớn, rủi ro, skill bước code, kèm mức Chắc/Khá/Đoán; không có plan chi tiết | Plan đầy đủ (phạm vi đối chiếu task, file/lớp, cách test + môi trường, câu hỏi mở), người dùng duyệt | JN chi tiết hơn; có thể thêm mức đề xuất vào câu hỏi mở (Q1) |
| Nhánh, chỗ làm | Agent tạo nhánh + worktree riêng mỗi task, dọn sau merge | Hỏi/kiểm nhánh, tự checkout nhánh task đã có khi cây sạch; tạo nhánh chỉ khi được nhờ; không worktree | M5 |
| Staging | `<branch>-into-staging` từ `staging`, PR vào `staging`; test staging trước PR `main` | Người dùng nhờ thì merge thẳng nhánh task vào `staging` rồi push | M3 |
| Self-review | Bước 4, report `Status: resolved` là cổng mở PR | Bước 5, report `Status` (đã chốt M5/M6 review) | Đã gộp, chỉ còn đổi số bước khi sửa `running-task` |
| Quyết định của người | Ghi nhật ký quyết định có cột agent đề xuất / người chọn | Câu trả lời ghi vào plan; Nhật ký ghi lần người dùng sửa/bác | Q1 |
| You-ra | Đặt 3 status khi được phép (bắt đầu code, mở PR staging, mở PR main) | Chỉ đọc task (bước 1); tạo task qua `create-task` | Q3 |
| Release | Luật cứng: có migration / nhiều PR deploy theo thứ tự / config, secret, quyền mới / cấu hình bên thứ ba → release plan | Không có | Q4 |
| Báo cáo | Sau mỗi bước 1 khối "step n/8: passed/blocked, Evidence, Next" | 1 báo cáo cuối (mục "Báo cáo") | Ít ảnh hưởng; không đề xuất đổi |

## 3. Phụ thuộc hạ tầng hub và tương ứng ở Woof-space

| Thứ YP dùng | YP | Tương ứng Woof-space / JN | Đề xuất |
|---|---|---|---|
| Doc task | `<hub>/tasks/<slug>/docs/task.md` (task lẻ), `docs/execution_notes/<subtask>.md` (epic) | `orphan-tasks/<slug>/docs/<file>.md`, `epics/<slug>/docs/` | Map `tasks/` → `orphan-tasks/`; tên file theo doc đã có |
| Mã nguồn | Worktree `apps/<app>` từ bare clone `repos/` | Symlink `repos/<repo>` → `Backend|Frontend/<repo>`, làm thẳng trên checkout của người dùng | Giữ JN (M5) |
| Config test | `<hub>/test-env/<app>.md`, `.env.<app>-staging` | `test-env/<local\|staging>.md`, `.env.local`, `.env.staging`, `.env.dbstaging` | Giữ JN |
| DB local | Container (Colima) + `syncing-local-test-db` | Không có; local dùng DB staging dùng chung | M7 |
| You-ra | `youra.py` + `~/.config/yp-agent/youra.env` | MCP `you-ra` | Dùng MCP |
| Hook | `guard_bash.py`: hỏi trước mỗi lệnh ghi DB staging, chặn DDL; kiểm report trước `gh pr create` | Không có hook; `staging.md` §3 tự đọc lại file seed | Hook để mảng Rule nền và hook (Q4 review đã chốt) |
| Tìm code | `research-agent` | Agent `Explore` | Dùng `Explore` |
| Bot | `yp-task-bot`, bot mode | Không có | Không cần |
| Rule C (an toàn vận hành) | `rules/03-operational-safety.md`, được trỏ từ nhiều skill | Rải ở `testing-api` "Không được", `investigating-bug` | Để mảng Rule nền |

## 4. Mâu thuẫn cần chốt

**M1 — Test-first bằng file test tự động**
- YP: `shared/test-first.md` bước 2: viết test nhỏ nhất fail đúng lý do, theo style test của app; `handling-quick-task`
  Gotchas "Small is not a reason to skip the test"; `implementing-task` bước 2 hỏi thêm scaffolding nếu app chưa có test.
- JN: memory "Không tự thêm file test tự động vào source code, kiểm chứng bằng gọi thật API"; `rules/testing.md` không viết
  test mock cho phần cần test tích hợp.
- Ảnh hưởng: chép nguyên bước test-first sẽ khiến assistant thêm `*_test.go`/`*.spec.ts` vào repo.
- Lựa chọn: (a) giữ JN, chỉ lấy baseline, "chạy chứ không đọc", "không nới test"; (b) test-first chỉ khi repo có bộ test và
  người dùng đồng ý trong plan của task đó; (c) theo YP.
- ★ (a) — memory đã nói rõ và người dùng từng yêu cầu gỡ toàn bộ test assistant viết.

**M2 — Mở PR là bước của luồng task**
- YP: `running-task` bước 5–6 gọi `opening-pr` (push, `gh pr create`), cổng "PR open"; `opening-pr` tự push nhánh task.
- JN: memory "Không đề xuất commit/push — người dùng tự làm"; `running-task` "Không được… commit, push, tạo PR… hay đề xuất".
- Ảnh hưởng: chép bước PR sẽ làm luồng task kết thúc bằng câu hỏi/hành động push mà người dùng không muốn.
- Lựa chọn: (a) giữ JN, không có bước PR; khi người dùng chủ động nhờ mở PR thì theo checklist ngắn trong
  `rules/git-workflow.md` (base sạch, không commit staging lọt vào, self-review `resolved` mới hơn commit cuối, mô tả chỉ tóm
  tắt + link task); (b) thêm skill `opening-pr` rút gọn, chỉ chạy khi được nhờ; (c) theo YP.
- ★ (a) — việc mở PR hiếm và ngắn, vài dòng rule đủ, không cần skill riêng.

**M3 — Đường lên staging**
- YP: rule I + `opening-pr` Step 4: tạo `<branch>-into-staging` từ `origin/staging`, merge nhánh task vào, mở PR vào `staging`.
- JN: memory "Merge vào staging nghĩa là merge thẳng nhánh task đã push vào staging, không tách nhánh trung gian".
- Ảnh hưởng: lịch sử `app-api` cho thấy cả hai kiểu cùng tồn tại (`feat/yp-1861-…-into-staging` của người khác;
  `Merge branch 'feat/1770-…' into staging` của bạn).
- Lựa chọn: (a) giữ memory; chỉ lấy từ YP "không merge `staging` vào nhánh task, sửa luôn trên nhánh task"; (b) theo YP cho
  repo team quy định; (c) hỏi mỗi lần.
- ★ (a) — memory đến từ lần người dùng phải tự merge lại vì luồng nhánh trung gian.

**M4 — Mô tả PR**
- YP: `opening-pr` Output template: Why / What / How tested / Self-review / Release notes / Links.
- JN: memory "Mô tả PR chỉ tóm tắt thay đổi" (kèm link task), M5 review đã chốt không chép report vào PR.
- Lựa chọn: (a) giữ memory, phần test/release ghi vào doc task; (b) thêm mục Release notes khi có migration/config.
- ★ (a) — người dùng đã tự sửa PR bỏ đúng các mục này.

**M5 — Nhánh và worktree do agent tạo**
- YP: `running-task` bước 2 tạo nhánh + worktree (`bootstrapping-workspace`, `git switch -c`); Cleanup đề xuất xoá worktree.
- JN: memory "không tự tách nhánh hay tạo worktree", "tự checkout nhánh task đã có khi cây sạch"; `running-task` Trước khi
  bắt đầu mục 4.
- Lựa chọn: (a) giữ JN; (b) cho tạo nhánh mặc định ở bước 2.
- ★ (a) — memory chốt sau 2 lần người dùng sửa.

**M6 — Tên nhánh và commit message**
- YP: rule I: nhánh `<type>/yp-<id>-<desc>`; commit tiếng Anh `<type>: <summary>`.
- JN: `running-task` mục 4: `<loại>/<mã task>-<tên ngắn>` (vd `fix/1445-…`); `rules/git-workflow.md`: commit ngắn, tập trung
  why. Thực tế của bạn trên `app-api`: nhánh `feat/1770-classify-backend-errors`, commit `YP-1770: <summary>`.
- Ảnh hưởng: chỉ khi assistant tạo nhánh/commit theo lời nhờ.
- Lựa chọn: (a) đổi mẫu JN sang `<type>/yp-<id>-<desc>` theo team; (b) giữ mẫu JN, thêm mẫu commit `YP-<id>: <summary>` đúng
  thói quen hiện tại; (c) theo YP cả commit.
- ★ (b) — bám thói quen thật của bạn; đổi sang `yp-` thì cần bạn xác nhận vì đó là quy ước team.

**M7 — DB khi test local**
- YP: `testing-api` mode `local` ghi thoải mái vì DB local là container riêng; dữ liệu qua `syncing-local-test-db`.
- JN: `testing-api/SKILL.md` bảng môi trường cũng ghi local "Thoải mái — DB local dùng để test", nhưng `test-env/local.md`
  ghi app-api local trỏ DB staging dùng chung, mọi lệnh ghi theo luật staging.
- Ảnh hưởng: bảng trong skill JN dễ khiến ghi data lên DB staging mà không có test plan.
- Lựa chọn: (a) sửa bảng skill: local ghi theo config môi trường (DB dùng chung → luật staging); bỏ `syncing-local-test-db`;
  (b) dựng DB local container theo YP và thêm `syncing-local-test-db`; (c) giữ nguyên.
- ★ (a) — đúng hạ tầng hiện có, tránh ghi nhầm data dùng chung.

## 5. Câu hỏi khác

- **Q1** — Lấy `asking-for-decisions` tới mức nào? (a) chỉ thêm vào câu hỏi mở của plan: mỗi câu có lựa chọn + đề xuất kèm mức
  Chắc/Khá/Đoán và căn cứ; (b) cả mẫu 7 dòng cho mọi câu hỏi; (c) thêm cả nhật ký quyết định riêng. ★ (a) — khớp preference
  "giải thích khác biệt các phương án"; Nhật ký JN đã thay nhật ký quyết định cho `running-retro`.
- **Q2** — Có đưa `writing-style` (9 quy tắc viết cho người đọc) vào JN không, và đặt ở đâu? ★ Có, gộp ngắn vào `rules/core.md`
  mục Personality/giọng điệu thay vì file mới — JN chỉ nạp rule qua `@import` cố định.
- **Q3** — `running-task` có cập nhật status You-ra không (3 status, hỏi quyền 1 lần mỗi task)? ★ Chỉ `In progress` khi bắt
  đầu code, có hỏi quyền — 2 status PR gắn với việc mở PR mà người dùng tự làm (M2).
- **Q4** — Có cần release plan cho task lẻ? ★ Không thêm skill; thêm luật "cần ghi chú release" vào `running-task` bước 7: khi
  diff có migration, config/secret/quyền mới, hoặc nhiều PR phải deploy theo thứ tự → thêm mục "Release" vào doc task (bước
  làm, thứ tự, rollback từng bước rủi ro). Bản đầy đủ để mảng epic.
- **Q5** — Thêm bước so UI với Figma bằng ảnh chụp cho task FE (từ `implementing-task` bước 4)? ★ Có, gộp vào
  `running-task` bước 6 phần UI và agent `ui-design` — `rules/testing.md` đã yêu cầu thử trên trình duyệt, chỉ thiếu phần so
  Figma.
- **Q6** — Gộp các điểm của `investigating-incident` (timeline deploy/config, timezone, ≥ 2 giả thuyết, "chưa rõ" hợp lệ) vào
  `investigating-bug`? ★ Có, chỉ thêm 1 bước timeline và 2 dòng Gotchas, không thêm skill.
- **Q7** — Lấy self-check lúc code (đi từng `CONV-n`, so "Mẫu chuẩn", grep cùng lỗi ở chỗ khác, baseline lint/test) vào
  `go-backend` mục "Trước khi code"/"Trước khi báo xong"? ★ Có — giảm phát hiện quy ước ở bước tự review, cùng nguồn
  `contexts/youpass/<repo>/` đã chép.
- **Q8** — Danh sách đồng bộ YP cho mảng này (`syncing-other-agents/yp-agent/sources.md`)? ★ Theo dõi `skills/testing-api/*`,
  `skills/running-task/SKILL.md`, `skills/handling-quick-task/SKILL.md` (phần self-check), `rules/09-git-workflow.md`,
  `shared/test-first.md`, `shared/asking-for-decisions.md`, `shared/writing-style.md`; thêm vào "Quyết định giữ" các lựa
  chọn của M1–M7.

## 6. Cấu trúc file JN sau khi gộp mảng này (đề xuất)

- Sửa `skills/running-task/SKILL.md` — mức đề xuất ở câu hỏi mở (Q1), luật ghi chú release ở bước 7 (Q4), status You-ra
  (Q3), so Figma ở bước 6 (Q5), mẫu tên nhánh/commit (M6), vòng "sửa sau review → review lại trước khi báo xong".
- Sửa `skills/go-backend/SKILL.md` — self-check `CONV-n`/"Mẫu chuẩn"/grep cùng lỗi, baseline trước khi sửa (Q7, M1).
- Sửa `skills/testing-api/SKILL.md` — bảng môi trường local theo config (M7).
- Sửa `skills/investigating-bug/SKILL.md` — bước timeline, timezone, ≥ 2 giả thuyết (Q6).
- Sửa `rules/git-workflow.md` — không tạo nhánh từ/merge `staging` vào nhánh task; checklist khi được nhờ mở PR (M2, M4);
  merge staging theo memory (M3).
- Sửa `rules/core.md` — quy tắc viết cho người đọc (Q2).
- Sửa `agents/ui-design.md` — so với Figma khi task có link thiết kế (Q5).
- Sửa `skills/syncing-other-agents/yp-agent/sources.md` — file theo dõi + "Quyết định giữ" (Q8).
- Sửa `skills/README.md` (bản đồ luồng) nếu Q4/Q5 đổi ai gọi ai.
- Không thêm skill mới cho mảng này.

## 7. Quyết định

| # | Chốt |
|---|---|
| M1 | Giữ J.E.A.N: không tự viết file test tự động; lấy mốc chạy lint/build/test trước khi sửa, kiểm bằng chạy thật, không nới test |
| M2 | Mở PR là bước 7 của `running-task` qua skill mới `opening-pr` (commit, push, PR vào nhánh chính) sau khi người dùng duyệt nội dung và lệnh |
| M3 | Giữ memory: lên staging bằng merge thẳng nhánh task; lấy thêm "không merge `staging` vào nhánh task" |
| M4 | Mô tả PR theo mẫu yp-agent: Why / What / How tested / Self-review / Release notes / Links |
| M5 | Giữ J.E.A.N: không tạo nhánh/worktree khi chưa được nhờ, tự checkout nhánh task đã có khi cây sạch |
| M6 | Giữ mẫu nhánh `<loại>/<mã>-<tên>`, thêm mẫu commit `YP-<mã>: <tóm tắt>` |
| M7 | `testing-api` local ghi theo DB app đang trỏ; không dùng `syncing-local-test-db` |
| Q1 | Câu hỏi mở của plan có lựa chọn, đề xuất kèm mức Chắc/Khá/Đoán và căn cứ; không nhật ký quyết định riêng |
| Q2 | 9 quy tắc viết cho người đọc vào `rules/core.md` |
| Q3 | You-ra: chuyển `In progress` khi bắt đầu code và ghi link PR, hỏi quyền 1 lần mỗi task |
| Q4 | Không thêm skill release; mục "Release" trong doc task khi có migration/config/quyền/thứ tự deploy, làm nguồn cho "Release notes" của PR |
| Q5 | So UI với Figma ở `running-task` bước 6 và agent `ui-design` |
| Q6 | `investigating-bug` thêm timeline, múi giờ, ít nhất 2 giả thuyết, "chưa rõ" là kết luận hợp lệ |
| Q7 | `go-backend` tự soát `CONV-n`, "Mẫu chuẩn", grep cùng lỗi, mốc trước khi sửa |
| Q8 | `sources.md` theo dõi thêm các file của mảng này và ghi các quyết định trên vào "Quyết định giữ" |
| Thêm 1 | PROC-1: phạm vi đã quét cùng kiểu lỗi ghi vào doc task và mục What của PR |
