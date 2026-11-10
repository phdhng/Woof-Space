# YP-1445 — app-agents-service: phân quyền route CMS/builder, khoá /ai-host/generate, SSRF sim-import

Task: [YP-1445](You-ra) — BUG, High, epic "[Security] Vá lỗ hổng bảo mật".

## Tiến độ

Task: YP-1445 · Repo/nhánh: app-agents-service @ fix/1445-security-auth-routes

- [x] 1. Xác định task
- [x] 2. Đọc ngữ cảnh
- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — 5 phát hiện mức thấp/thông tin; sửa 2 (import thừa ở factory, vị trí import), 3 ghi ở "Ngoài phạm vi"/"Rủi ro"
- [x] 6. Test — local, 7 role × 7 route + 5 case token: đạt
- [x] 7. Chốt

## Hiện trạng

- JWT dùng chung secret với app-api, nên token học sinh của app-api qua được `@jwt_required()` ở đây.
- 57 route chỉ có `@jwt_required()` cộng `/ai-host/generate` (bảng ở mục "Route đổi decorator").
- Trong các repo FE trên máy, chỉ `crm-ielts1984` gọi app-agents. App học sinh (`fe`, `homepage`) không gọi
  route nào. app-api gọi `/locate_info_listening` (đã có `@builder_operator_required` từ TASK-1434).
- Các trang CRM gọi app-agents (Quiz và Part, Migrate, Generate Builder, Google Reviews) mở cho
  `Administrator`, `Operator`, `Customer Service`, `Accountant`, `External Operator`
  (`crm-ielts1984/src/components/share/layout.tsx:45-50`).
- `/ai-host/generate` (`app/controllers/ai_host_controller.py:22`): nhận `prompt` + `model` (+ `image_link`,
  `stream`) từ body, gọi OpenRouter bằng API key của hệ thống, `max_tokens=10000`, không giới hạn độ dài prompt.
  - Nguồn gốc: commit `738b843` (Long To, 25/11/2025) "add api ai host", làm backend cho 1 chatbot thử nghiệm
    trong form sửa quiz của CRM (`crm-ielts1984` commit `244136d`, cùng ngày): khung chat chọn model OpenRouter
    (GPT-4o, Claude 4 Opus/Sonnet...), gửi kèm ảnh.
  - Chatbot đó là code mẫu chưa nối xong: URL gõ thừa dấu nháy (`/v1/ai-host/generate'`), gửi body dạng
    `useChat` (`messages`) trong khi backend bắt buộc `prompt`, còn sót `mockResponses` và tool `getLocation`.
  - CRM commit `e7f6a52` (05/12/2025) viết lại `chatbot/index.tsx` thành form sửa nội dung, bỏ hẳn lời gọi AI.
  - Hiện không có nơi gọi: tìm trong code và lịch sử git mọi nhánh của toàn bộ repo Backend/Frontend trên máy
    chỉ thấy 2 commit CRM trên. Chưa kiểm log truy cập thật trên ingress/production.
- `/quizzes/sim-import`: `files_api_base`, `cms_assets_base` lấy từ body; `client.upload_file` gửi
  `Authorization: Bearer <token người gọi>` tới `files_api_base`. Khi body không có, service dùng hằng
  hard-code `https://api.youpass.vn` / `https://cms.youpass.vn` (`app/services/sim_import/service.py:16-17`),
  nên kể cả trên staging cũng upload ảnh lên production.
- `builder_operator_only_required` (`middleware/builder_auth.py:28`) dùng `WRITING_BUILDER_ALLOWED_ROLE_NAMES`
  (Administrator, Operator, tech_admin) thay vì `BUILDER_OPERATOR_ONLY_ROLE_NAMES` = {Operator}.

## Plan

**Phạm vi** (theo mô tả task)
1. Decorator kiểm role cho nhóm CMS/builder — từ task. Cho mọi role trừ học sinh
   (`directus_roles.public_id = 'END_USER'`) — Hùng đã chốt. Token thiếu claim `role` hoặc role không tồn tại
   → 403, giống `builder_operator_required`.
2. `/ai-host/generate`: tắt tạm bằng cách comment phần đăng ký blueprint, chưa thêm kiểm role/whitelist
   model/giới hạn token — Hùng chốt (route không có nơi gọi). Bật lại thì phải làm đủ 3 việc đó.
3. `/quizzes/sim-import`: `files_api_base`, `cms_assets_base` lấy từ config, bỏ khỏi body — từ task.
4. `builder_operator_only_required` chỉ cho `Operator` — từ task.

**Thay đổi**
- `app/utils/const.py` — hằng — thêm `END_USER_ROLE_PUBLIC_ID = "END_USER"`.
- `app/models/directus_role.py` — model — map thêm cột có sẵn `public_id` (nullable; không đổi schema).
- `middleware/builder_auth.py` — middleware —
  - tách phần kiểm role của `_require_builder_roles` thành hàm nhận điều kiện trên `DirectusRole`, để dùng chung.
  - thêm `staff_required`: chặn role có `public_id = END_USER`.
  - `builder_operator_only_required` đổi sang `const.BUILDER_OPERATOR_ONLY_ROLE_NAMES`.
- `app/controllers/*` (19 file, bảng dưới) — controller — thay `@jwt_required()` bằng `@staff_required`
  (decorator đã tự `verify_jwt_in_request`); bỏ import `jwt_required` nếu không còn dùng.
- `app/factory.py` — đăng ký blueprint — comment `register_blueprint(create_ai_host_controllers(), ...)`
  (đã làm; app khởi động được, 86 route, không còn `/ai-host/generate`).
- `app/controllers/sim_import_controller.py` — controller — không đọc `files_api_base`, `cms_assets_base` từ
  body; cập nhật docstring body.
- `app/services/sim_import/service.py` — service — bỏ 2 tham số trên và 2 hằng hard-code, dùng
  `app_config.YOU_PASS_API_BASE` và `app_config.CMS_API_BASE` (cùng cách các service khác đang dùng, vd
  `content_extraction_service.py:38,47`).

**Route đổi decorator** (57 route, không tính `/ai-host/generate` đã tắt)

| Controller | Route |
|---|---|
| builder_batch | `POST /builder-batches`, `GET /builder-batches`, `GET /builder-batches/<id>`, `POST /builder-batches/<id>/retry`, `GET /builder-quizzes`, `PATCH /builder-quizzes/<id>/has-guided-retry`, `GET /builder-quizzes/<id>/questions` |
| google_review | `POST /google-reviews/scrape` |
| guided_retry | `POST /guided-retry/generate`, `GET /guided-retry/quiz/<id>/status`, `POST /guided-retry/process/import`, `DELETE /guided-retry/practice-flow`, `POST /guided-retry/practice-question/snippet-transcribe` |
| locate_info | `POST /locates` |
| migrate | `POST /migrate-data`, `POST /migrate-data-rule-based`, `POST /migrate-quizzes-rule-based`, `GET /migrate-data/<id>` |
| mock_test | `GET /mock-tests/book-codes`, `POST /mock-tests`, `PATCH /mock-tests/<id>` |
| part | `POST /parts`, `GET /parts/<id>`, `POST /parts/<id>/vocab/sync-sentence-times`, `POST /parts/<id>/guided-retry/fix-audio-times` |
| quiz | `POST /quizzes`, `GET /quizzes/max-practice-listing-priority`, `GET /quizzes/<id>`, `PATCH /quizzes/<id>` |
| quiz_import_json | `POST /quizzes/import-json`, `POST /quizzes/<id>/update-json`, `POST /vocabs/enrich` |
| quiz_split | `POST /quizzes/<id>/split` |
| quiz_tag_search | `POST /quiz-tag-searches`, `GET /tag-searches` |
| sample_answers | `POST /process-quiz-sample-answers`, `GET /task-status/<task_id>` |
| sim_import | `POST /quizzes/sim-import` |
| speaking_builder | `POST /speaking-builder/generate`, `/process/import`, `/process/backfill-suggested-vocabs`, `/process/backfill-passed-paths-nodes` |
| speaking_root_import | `POST /speaking-root/import` |
| study_curriculum_import | `POST /study-curriculum/import`, `POST /study-curriculum/practice-plan-catalog/migrate` |
| text_to_speech | `POST /text-to-speech/generate`, `POST /text-to-speech/batch` |
| upload_quiz | `POST /quizzes/import`, `GET /migrate-processes`, `GET /migrate-processes/statuses`, `GET/PATCH /migrate-processes/<id>`, `POST /audio/normalize` |
| vocab | `POST /vocab`, `GET /vocab/raw/<part_id>`, `POST /vocabs` |
| vocab_import | `POST /vocab/import` |

**Rủi ro cần biết**
- Người gọi app-agents ngoài các repo trên máy (Directus extension, script nội bộ, n8n...) bằng token học sinh
  hoặc token không có claim `role` sẽ nhận 403 sau khi deploy.
- Mọi role staff (kể cả Teacher và role thêm sau này) vẫn gọi được cả 57 route, gồm route sửa/xoá quiz và route
  gọi LLM/TTS.
- `builder_operator_only_required` chỉ còn `Operator`: Administrator và tech_admin mất quyền vào
  `/operation/builder/prompts*`, `/llm-config`, `/available-models`.
- `/ai-host/generate` tắt hẳn: nếu có người gọi ngoài các repo trên máy (chưa kiểm log ingress) sẽ nhận 405 (route
  `/<path:path>` chỉ nhận OPTIONS có sẵn của app làm mọi path lạ trả 405 thay vì 404).
- Định dạng lỗi auth của 57 route đổi: trước đây flask_jwt_extended trả 401 `{"msg": ...}` (sai chữ ký/định dạng
  là 422), nay trả 401 `{"error","message"}` giống các route builder. Báo FE CRM nếu có chỗ đọc `msg`/xử lý 422.
- sim-import dùng `app_config.CMS_API_BASE`, đọc từ biến `MIGRATE_CMS_API_BASE_STG` (mặc định cms-stg). Trước khi
  deploy prod, kiểm biến này trên prod trỏ CMS prod (các service khác đã dùng biến này dựng URL asset).

**Cách test**
- Môi trường: local — app-agents chạy trên máy (DB staging, `.env` của repo).
- Token: login staging `POST https://api-stg.youpass.vn/v1/login` (tài khoản trong `test-env`) cho Teacher và
  End User; các role còn lại ký trên máy bằng `MIGRATE_JWT_SECRET_KEY` của `.env` app-agents, claim `role` lấy từ id
  role thật trong `directus_roles` (SELECT trên DB staging).
- `python -m compileall app middleware`; venv không có pytest nên không chạy được `tests/`.
- Gọi thật mỗi role trên 4 route GET `@staff_required`, `POST /quizzes/sim-import` body rỗng (dừng ở validate,
  không ghi), `GET /operation/builder/logs` (`writing_builder_required`), `GET /operation/builder/prompts`
  (`builder_operator_only_required`); cộng các case token lỗi và `/ai-host/generate`.

**Câu hỏi mở**
- `/ai-host/generate` xử lý thế nào → tắt tạm (comment), chưa xử lý security cho route này
- Môi trường test → local; token login từ app-api staging, role không có tài khoản test thì ký trên máy

## Kết quả test

`compileall` qua; app khởi động, 86 route.

| Role (public_id) | 4 GET `@staff_required` | sim-import `{}` | `/operation/builder/logs` | `/operation/builder/prompts` |
|---|---|---|---|---|
| End User (END_USER) | 403 | 403 | 403 | 403 |
| Teacher (TEACHER) | 200 | 400 validate | 403 | 403 |
| Accountant (NULL) | 200 | 400 validate | 403 | 403 |
| Customer Service (CS) | 200 | 400 validate | 403 | 403 |
| External Operator (NULL) | 200 | 400 validate | 403 | 403 |
| Administrator (ADMIN) | 200 | 400 validate | 400 (qua auth, thiếu query) | 403 |
| Operator (OPS) | 200 | 400 validate | 400 (qua auth, thiếu query) | 200 |

4 GET: `/mock-tests/book-codes`, `/tag-searches`, `/migrate-processes/statuses`, `/builder-batches`.

Token login thật từ app-api staging, gọi app-agents local: End User → 403 ở 4 GET và `/operation/builder/prompts`;
Teacher → 200 ở 4 GET, 403 ở `/operation/builder/prompts`. Khớp kết quả token ký trên máy.

| Case | Kết quả |
|---|---|
| Không gửi token | 401 |
| Token sai chữ ký/định dạng | 401 |
| Token không có claim `role` | 403 |
| `role` là UUID không có trong `directus_roles` | 403 |
| `POST /ai-host/generate` (Operator) | 405, route không còn |

Chưa kiểm: phần sim-import gọi ra `YOU_PASS_API_BASE` khi import thật (cần ghi quiz + upload ảnh); đã kiểm bằng
đọc code: body không còn trường nào quyết định host.

## Ngoài phạm vi

- `builder_auth.py` trả `f"Token không hợp lệ: {e}"` ra response (ERR-1 trong `app-context/app-security.md`).
- `const.WRITING_BUILDER_OPENROUTER_AVAILABLE_MODELS`: thiếu dấu phẩy sau `"deepseek/deepseek-v4-pro"`, hai model
  bị nối thành 1 chuỗi.
- `/speaking-builder-test/single-prompt` không có decorator auth, nhưng chỉ trả 410 (deprecated).
- `app-context/app-security.md` (bảng cơ chế, mục bẫy 1445) và `app-context/app-conventions.md` mục 4.6 Auth còn mô
  tả trạng thái cũ (`@jwt_required()` trần, builder-batch không check role, `builder_operator_only_required` cho cả
  Administrator).
- Comment trong `app/services/builder_batch_by_question_worker.py:21`, `builder_batch_listening_worker.py:10` còn
  nhắc `@jwt_required()` (lý do vẫn đúng, chỉ tên decorator cũ).
- `app-security.md` AI-1 yêu cầu route gọi LLM/TTS dùng `@builder_operator_required` hoặc role tương ứng; các
  route `guided-retry/generate`, `speaking-builder/generate`, `text-to-speech/*`... nay dùng `staff_required`
  theo quyết định chỉ chặn END_USER.
- `staff_required` thêm 1 truy vấn `directus_roles` theo khoá chính mỗi request (giống decorator builder có sẵn).

## Nhật ký

- 2026-11-05 — bước 1→3 — đọc task, kiểm kê route, tìm FE gọi app-agents, tạo nhánh theo tên Hùng đặt, viết
  plan — làm lại: không
- 2026-11-05 — bước 3 — Hùng hỏi `/ai-host/generate` có ai dùng và để làm gì; tra code + lịch sử git, ghi vào
  "Hiện trạng" — làm lại: không
- 2026-11-05 — bước 3 — Hùng chốt tắt tạm `/ai-host/generate` thay vì whitelist/giới hạn token; đã comment đăng
  ký blueprint, app khởi động được — làm lại: bỏ phương án whitelist + giới hạn token cho route này
- 2026-11-05 — bước 3→4 — Hùng chốt 60 route chỉ chặn END_USER (blacklist) — làm lại: bỏ whitelist 6 role
  theo trang CRM
- 2026-11-05 — bước 4→6 — code xong, review (code-reviewer) 5 phát hiện thấp, sửa 2; test local bằng token ký
  trên máy vì app-api local không chạy được (RabbitMQ) và `.env.staging` thiếu base URL — làm lại: đổi thông báo
  403 của `staff_required` cho đúng cả case role không tồn tại
- 2026-11-05 — bước 7 — Hùng nhắc task chỉ ở app-agents, không cần chạy app-api để lấy token — làm lại: bỏ phần
  app-api khỏi "Cách test", ghi feedback vào memory
- 2026-11-05 — bước 6 — Hùng chỉ base login staging `https://api-stg.youpass.vn`; test lại bằng token thật
  (Teacher, End User), khớp kết quả cũ — làm lại: không
- 2026-11-05 — sau bước 7 — Hùng nhờ commit, tạo PR vào main và merge staging: commit `a6380ed`, PR
  ielts-lms/app-agents-service#135, merge vào `staging` (`bc3ef9f`, không conflict, app khởi động được) — làm lại: không
