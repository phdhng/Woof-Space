# YP-1770 — Gom và phân loại lỗi backend bằng AI, gửi lỗi critical vào group Lark chung

- Task: YP-1770 (epic `[Team] OKR Quý VI`)
- Technical design: https://youra.youpass.vn/documents/aaa4ef84-b86e-48fc-bfa2-c440cb86f900

## Tiến độ

Task: YP-1770 · Repo/nhánh: app-api @ `feat/1770-classify-backend-errors` (checkout từ `feature/tracking-log-error-system`), base `0c11328db`

- [x] 1. Xác định task
- [x] 2. Đọc ngữ cảnh
- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — 4 lượt, đã xử lý hết (xem mục Review)
- [x] 6. Test — cron local với Mongo staging 7 lượt đạt; gọi AI thật trên staging với `ag/gemini-4-hydrogen-high` (AntiYouPass) 3 lượt đạt: phân loại, gửi Lark, đánh giá lại, chạy lại không lặp
- [x] 7. Chốt — đã merge vào staging (914e52363), doc You-ra cập nhật

## Plan

**Phạm vi** (theo mô tả task, đợt 1)
- `ReportError` ghi lỗi backend vào `error_events` (level `warning`, chuỗi hàm gọi, fingerprint, tags) — từ task.
- Trường mới trên `error_issues`/`error_events`, trả qua API CRM có sẵn; cập nhật `DB-TABLES.md` — từ task.
- Cron `classify_errors` (4h sáng giờ VN): gom lỗi mới theo fingerprint, nhóm đã có pattern thì gán thẳng, nhóm mới gửi Claude Sonnet theo lô để gán pattern, `pattern_type`, level, độ tin cậy, lý do; pattern dưới 80% ghi "AI chưa chắc" và đánh giá lại khi có lỗi mới — từ task.
- AI chưa đọc source code: cron gọi gateway AntiYouPass (`https://tech-proxy.youpass.vn/v1`, `antiyoupass.base_url` trong `config.yaml`) qua `OpenRouterRepo` có sẵn với provider `antiyoupass`, key riêng `ERROR_TRACKING__ANTIYOUPASS_API_KEY` (không dùng chung `ANTIYOUPASS__API_KEY` của các tính năng AI khác; trống thì lượt gọi fail `reason=api_key_missing`), 1 lượt; model, `max_tokens` và system prompt ở dòng `ERROR_CLASSIFY`; phần gọi AI tách thành 1 hàm để sau cho AI đọc code — người dùng chốt.
- Hàm dựng và gửi tin Lark critical dùng chung; cuối cron gửi tin tổng hợp lỗi backend critical — từ task. Mỗi pattern 1 khối gạch đầu dòng: tiêu đề, Pattern, Nguồn (service · tính năng), Mức độ (kèm độ tin cậy AI, "AI chưa chắc" khi dưới ngưỡng), Lý do, Số lần (mới/tổng), Lỗi gần nhất (giờ VN và nội dung, cắt 500 ký tự), Hàm gọi (3 dòng đầu của chuỗi hàm/stack), Tags (id để tra cứu, đã che dữ liệu nhạy cảm), Trang (lỗi FE), Chi tiết (link You-ra, không có thì ghi id issue); mục không có giá trị thì bỏ (lỗi trình duyệt không có Pattern, Lý do) — người dùng chốt.
- Đổi thang level sang `critical/error/warning/log` ở phần model dùng chung (code của YP-1557), sửa 2 file test có sẵn theo thang mới và ghi lại các chỗ đã sửa — từ task, người dùng đồng ý.
- Thêm `ReportError` vào các chỗ báo lỗi (đợt 2–4) và xoá Lark cũ (đợt 5): không thuộc đợt này.

**Thay đổi**
- `app-api/internal/models/error_tracking.go` — model — thang 4 level, trường mới, hằng `classify_status`, `level_source`, `grouping`.
- `app-api/internal/repositories/error_tracking.go` — repository — index mới, upsert theo thang mới, `Summary` đếm `critical`, các hàm cho cron.
- `app-api/internal/dtos/error_tracking.go`, `internal/services/error_tracking_replay.go`, `internal/services/error_tracking_cms.go` — dto/service — `critical_events_24h`, luật replay theo `critical`.
- `app-api/internal/services/error_tracking_backend.go` (mới) — service — `ReportError`.
- `app-api/internal/services/error_tracking_classify.go` (mới) — service — `RunClassifyErrorsJob`, hàm gọi AI phân loại.
- `app-api/internal/services/error_tracking_lark.go` (mới) — service — dựng và gửi tin Lark critical.
- `app-api/cmd/classify_errors.go`, `internal/jobs/classify_errors.go` (mới), `cmd/root.go` — cmd/jobs — lệnh `classify_errors --start`.
- `app-api/provision/k8s/production/` (mới) — hạ tầng — CronJob `"0 21 * * *"`.
- `app-api/config/config.go`, `config/config.yaml`, `env.staging` — config — `error_tracking.classify.*` (env `ERROR_TRACKING__CLASSIFY__*`), `error_tracking.backend.lark_critical_webhook_url` (env `ERROR_TRACKING__BACKEND__LARK_CRITICAL_WEBHOOK_URL`), `error_tracking.backend.youra_base_url` (domain You-ra dựng link "Chi tiết" trong tin Lark, dùng chung với luồng gửi Lark lỗi FE của nhánh `feature/tracking-log-error-system`); key AI là `error_tracking.antiyoupass_api_key` (env `ERROR_TRACKING__ANTIYOUPASS_API_KEY`), base URL và timeout theo config `antiyoupass` có sẵn.
- `app-api/internal/models/openrouter.go`, `internal/repositories/openrouter.go` — model/repository — field `APIKey` của request AI, có thì thay key của provider.
- `app-api/script/<ngày>_yp_1770_error_classify_config.sql` (mới) — script — dòng `ERROR_CLASSIFY` trong `public.configuration`.
- `app-api/docs/08_error_tracking/DB-TABLES.md` — docs.

**Cách test**
- Môi trường: local, Mongo staging `mg-youpass` (URI trong `.env` của app-api, lấy từ app-socket); dữ liệu test đánh dấu `feature = test_yp1770`, xoá sau khi xong.
- `go build ./...`, `go vet ./...`, `go test` các package error tracking.
- Chạy `classify_errors --start` local. Phần gọi AI cần key và URL yp-router trong `.env` và dòng `ERROR_CLASSIFY` trên DB.

**Câu hỏi mở**
- Doc tiến độ để ở đâu → Woof-space, file này.
- 2 file test của YP-1557 đang kiểm `fatal` → sửa luôn sang `critical`, ghi lại.
- Ghi dữ liệu test vào Mongo staging → đồng ý, chỉ bản ghi đánh dấu `test_yp1770`.
- Pattern FE đang `fatal` trên staging → J.E.A.N chạy script đổi sang `critical`: đã chạy 22/11, 1 pattern (`2b889813733b7c2d175bf4ac7d2a2bec`, youpass-homepage) đổi xong, không còn pattern `fatal`.
- Provider AI → AntiYouPass (config `antiyoupass` có sẵn) với key riêng `ERROR_TRACKING__ANTIYOUPASS_API_KEY`; không thêm biến Deepgram vì cron không dùng.
- Model → `ag/gemini-4-hydrogen-high` trên AntiYouPass. Gateway không có Sonnet 5 (`cc/claude-sonnet-5` 404 "No active credentials for provider: claude"; `ag/claude-sonnet-5`, `ag/claude-sonnet-5-5` 404 ở upstream), và `ag/claude-sonnet-4-6` chập chờn: 4/8 lượt gọi trả HTTP 200 kèm câu "Claude Sonnet 4.6 is no longer available..." thay cho câu trả lời. So 5 model Gemini 4 với Sonnet 4.6 trên prompt phân loại (4 nhóm lỗi, 2 lượt mỗi model): hydrogen-high 11–15s, JSON đúng 2/2, chấm gần Sonnet nhất (PayOS timeout `error`, MISA 500 `critical`, email `warning`/`error`); hydrogen-medium nhanh hơn nhưng chấm cao hơn; neon-high 1/2 JSON bị cắt; carbon-high quá 120s cả 2 lượt; argon-medium chấm PayOS timeout `critical`.
- Cron không gọi được AI thì sao → nhóm lỗi giữ `pending`/`failed`, không hiện trên CRM; mỗi lần cron sau lấy lại cả lỗi `pending` và `failed` (trong thời hạn giữ event) để đánh giá lại; không giới hạn số lần thử, không dùng model dự phòng.

## Chỗ đã sửa trong code của YP-1557

Thang level `fatal/error/warning` → `critical/error/warning/log`, cùng các trường mới cho lỗi backend:

- `internal/models/error_tracking.go`: bỏ `ErrorLevelFatal`, thêm `ErrorLevelCritical`, `ErrorLevelLog`; `IsValidErrorLevel` nhận 4 level; thêm hằng `ErrorTypeBackend`, `ErrorClassifyStatus*`, `ErrorLevelSource*`, `ErrorGroupingAI`; `ErrorIssue` thêm `pattern_type`, `description`, `fingerprints`, `grouping`, `level_source`, `level_confidence`, `level_reason`, `evaluated_at`, `reevaluation_count`, `last_notified_at`; `ErrorEvent` thêm `fingerprint`, `level`, `level_confidence`, `level_source`, `classify_status`, `classify_attempts`, `classified_at`, `lark_sent`, `lark_sent_at` (đều `omitempty`, lỗi FE không ghi).
- `internal/repositories/error_tracking.go`: upsert lỗi FE so level theo 4 mức (`log < warning < error < critical`); `ErrorSummaryRow.FatalEvents24h` → `CriticalEvents24h`, `Summary` đếm critical theo `level` của lần lỗi (lỗi backend) hoặc level của issue (lỗi FE); `EnsureIndexes` gọi thêm `ensureBackendIndexes`.
- `internal/dtos/error_tracking.go`: `ErrorDailyCount.Fatal` → `Critical`, thêm `Log`; `ErrorStatsSummary.FatalEvents24h` (`fatal_events_24h`) → `CriticalEvents24h` (`critical_events_24h`). CRM cần đổi theo.
- `internal/services/error_tracking_cms.go`: thống kê theo ngày đếm `critical`, `log`; truyền `critical_events_24h`.
- `internal/services/error_tracking_replay.go`: replay cấp cho `critical`/`error` (trước là `fatal`/`error`), `critical` được gấp đôi hạn mức tuần.
- `internal/repositories/error_tracking_test.go`, `internal/services/error_tracking_test.go`: đổi `ErrorLevelFatal` → `ErrorLevelCritical`, `FatalEvents24h` → `CriticalEvents24h`, `Fatal` → `Critical`; 2 case "level không hợp lệ" đổi giá trị thử từ `critical` (nay hợp lệ) sang `fatal`. Không thêm test mới.
- Lỗi FE gửi level `fatal` giờ bị loại như level không hợp lệ; SDK FE phải gửi `critical`.

## Review

5 nhóm review (logic, bảo mật, dữ liệu-hiệu năng, logging, chất lượng-quy ước), phát hiện đã kiểm với code:

- Đã sửa: đếm `event_count` 2 lần khi cron chạy lại (đánh dấu lần lỗi trước, cộng theo số đã đổi); gom nhóm bằng aggregate theo fingerprint thay vì đọc từng lần lỗi; thêm user theo lô; query đánh giá lại theo `created_at` để dùng index; đánh giá lại cập nhật lần lỗi trước rồi mới tới pattern; giới hạn số lượt ghi lỗi chạy nền (64) và log khi bỏ; scrub thêm khoá bí mật và dãy số dài trong lỗi backend; chặn mention `<at` trong tin Lark; `user_id` lấy từ tags đã scrub; Redis lock quanh cron; timeout riêng cho bước phân loại và đánh giá lại, bước gửi Lark luôn chạy; cắt danh sách pattern gửi AI theo `max_patterns_in_prompt`; log `ai.call.ok`/`ai.call.failed` 1 dòng mỗi lần gọi, `error_tracking.lark.sent`/`.failed`, tổng kết `error_tracking.classify.done`/`.failed`; job trả lỗi, lệnh thoát mã 1, CronJob `backoffLimit: 0`, `restartPolicy: Never`; webhook Lark và CRM URL ở cấp `error_tracking`; tên cấu hình AI là hằng `ErrorClassifyConfigKey`; dùng lại `extractEmbeddedJSONObject`, `errorUserKey`.
- Đã sửa theo quyết định của người dùng: AI gán nhóm lỗi vào pattern với level cao hơn thì nâng level pattern lên (chỉ bước đánh giá lại mới hạ), để các lần lỗi sau của nhóm không bị tụt level; `SendLarkNotification` (`internal/services/lark.go`, hàm dùng chung) trả lỗi khi Lark trả status khác 200, để lỗi critical gửi thất bại không bị đánh dấu đã gửi. Các chỗ gọi khác đều bỏ qua hoặc chỉ log lỗi; riêng endpoint gửi Lark giờ trả lỗi thay vì báo thành công khi Lark từ chối.
- Giữ: log tổng kết cron và `ai.call.ok` ở mức Info theo quy ước repo.

Lượt 2 (logic, dữ liệu-hiệu năng, chất lượng-quy ước) trên cron viết lại và các phần sửa sau lượt 1:

- Đã sửa: hạn thời gian của từng bước chỉ áp cho lượt gọi AI, các lệnh ghi DB chạy đủ để câu trả lời AI không bị lưu dở; fingerprint được gắn vào pattern trước khi đánh dấu lỗi đã phân loại, cron dừng giữa chừng thì lần sau vẫn tìm được pattern; hết giờ đúng lúc gọi AI thì dừng, để nhóm lỗi nguyên `pending`; pattern trùng khoá (để lại bởi lần chạy dừng giữa chừng) đọc lại bản trong DB; chỉ cập nhật level pattern trong bộ nhớ khi DB thật sự đổi; bộ lọc cập nhật lỗi thêm cận dưới `since`; `SendLarkNotification` coi HTTP 200 kèm `code != 0` là lỗi; lỗi gửi Lark chỉ log 1 dòng; lỗi lấy lock Redis và lỗi DB trong cmd có log `error_tracking.classify.failed` kèm `reason`; dọn code (helper `groupFingerprints`, `patternEvaluationSet`, `errorLevelOrder`, `common.Deduplicate`, `task` đặt ở chỗ gọi, bỏ comment thừa).
- Đã sửa theo quyết định của người dùng: AI chấm nhóm thấp hơn level pattern thì lỗi lấy level của pattern; `max_tokens` của dòng `ERROR_CLASSIFY` 8000 → 16000 (các dòng cấu hình AI khác trên staging đặt 8000–64000); nhóm lỗi chưa gửi AI lần nào được lấy trước nhóm đã `failed`, để nhóm lỗi mãi không chiếm suất của nhóm mới.
- Ghi lại: prompt gửi lại toàn bộ danh sách pattern ở mỗi lô cùng feature (chỉ tốn khi 1 feature có gần 200 pattern); gán nhóm vào pattern có sẵn tốn 3–4 lệnh DB mỗi nhóm (khoảng 8000 lệnh cho 2000 nhóm, chấp nhận với cron 1 lần/ngày).
- Bỏ: dữ liệu cũ level `fatal` (staging đã đổi, production chưa có dữ liệu, FE sẽ gửi 4 level; cần phát hành cùng CRM); thử lại không giới hạn (đã chốt).
- Ghi lại: pattern chưa có lần lỗi nào hiếm gặp khi cron dừng giữa chừng; `Summary` 24h và thống kê theo ngày có thể lệch nhau với lỗi backend chưa phân loại; `EnsureIndexes` timeout 30s.

Lượt 3 (bảo mật, chất lượng-quy ước) trên phần gọi AI:

- Đã sửa: dòng `ERROR_CLASSIFY` phải có provider `antiyoupass` (hằng `common.AIProviderAntiYouPass`); timeout 10 phút mỗi lần gọi; log `ai.call.failed` luôn có `provider`, hết giờ của bước ghi Warn.
- Ghi lại: HTTP client của config `antiyoupass` có timeout 120s (`antiyoupass.timeout`, dùng chung các tính năng AI khác), ngắn hơn timeout 10 phút của cron; lượt gọi quá 120s ghi `reason=call_failed` thay vì `call_timeout`.

## Kết quả test

- `go build ./...`, `gofmt`, `go test -vet=off ./internal/services/ ./internal/repositories/ -run 'Error|Replay'` → qua. `go vet` chỉ báo lỗi có từ trước ở file khác.
- Chạy `classify_errors --start` local (binary build từ nhánh), Mongo staging `mg-youpass`, Postgres staging (chỉ đọc cấu hình), Redis local, webhook Lark giả ở local. Dữ liệu seed: 3 pattern (warning; critical; critical đang ignored) và 8 lỗi `feature = test_yp1770`, staging không có lỗi backend nào khác.
  - Redis không phản hồi → 1 dòng `error_tracking.classify.failed reason=lock_failed`, thoát mã 1, không đụng dữ liệu.
  - Lark trả 500 → nhóm đã có pattern được gán đúng (level lấy theo pattern, `event_count`, `user_count` đúng); nhóm mới gọi AI lỗi `config_not_found` → `failed`, `classify_attempts = 1`; lỗi của pattern ignored được đánh dấu đã xử lý mà không gửi; lỗi critical giữ `lark_sent` trống; thoát mã 1.
  - Lark trả 200 kèm `code` 19024 → lỗi critical vẫn chưa đánh dấu đã gửi; thoát mã 1.
  - Lark trả 200 + thêm 1 lỗi mới vào nhóm đã gán → gửi 1 tin, đánh dấu `lark_sent`, `last_notified_at`; `event_count` của nhóm tăng đúng 1; thoát mã 0.
  - Chạy lại không có dữ liệu mới (`LOG_LEVEL=info`) → không gửi Lark lại, số đếm không đổi; dòng `error_tracking.classify.done` có đủ số liệu.
  - Webhook trống → 1 dòng `error_tracking.lark.skipped`, lỗi critical mới vẫn chưa gửi; lần sau có webhook gửi bù đúng 1 tin (`1 lần (tổng 3)`).
- Gọi thẳng `OpenRouterRepo.ChatCompletionFull` (provider `openrouter`, prompt của `ERROR_CLASSIFY`, 1 nhóm lỗi PayOS timeout) qua yp-router: `anthropic/claude-sonnet-5` → 404 "No active credentials for provider: anthropic"; `ag/claude-sonnet-4-6` → 11,4s, 2647 token vào, 439 token ra, trả đúng JSON (bọc trong khối ```json, `extractEmbeddedJSONObject` đọc được): pattern mới `payos_create_link_timeout`, level `warning`, 60%.
- Script `ERROR_CLASSIFY` đã chạy trên Postgres staging (dòng id 1432, provider `antiyoupass`, model `ag/gemini-4-hydrogen-high`, `max_tokens` 16000).
- Cron local gọi AI thật qua yp-router, Mongo staging, Redis local, webhook Lark thật. Seed 9 lỗi `feature = test_yp1770` thuộc 4 nhóm (PayOS timeout, MISA 500 khi xuất hoá đơn, SMTP timeout email chào mừng, AI chấm writing trả JSON hỏng); staging không có lỗi backend chưa phân loại nào khác.
  - Lần 1: 1 lô AI, 25,8s, 2878 token vào, 1674 token ra → 4 pattern mới: `misa_issue_vat_invoice_error` critical 85%, `payos_create_link_timeout` error 80%, `smtp_welcome_email_timeout` warning 78%, `writing_ai_invalid_json_response` warning 72%; tiêu đề, mô tả, lý do bằng tiếng Việt; lỗi `classified`, `event_count`/`user_count` đúng; gửi 1 tin Lark thật cho pattern critical, đánh dấu `lark_sent`, `last_notified_at`; thoát mã 0.
  - Lần 2 (thêm 1 lỗi SMTP "421 account suspended for sending spam"): gán thẳng theo fingerprint, đánh giá lại pattern chưa chắc → `warning` 78% lên `error` 85%, `reevaluation_count` 1, lỗi mới mang level `error`; 7,3s.
  - Lần 3 không có dữ liệu mới → không gọi AI, không gửi Lark.
- Dữ liệu test đã xoá (10 lỗi, 4 pattern, 10 user); dòng `ERROR_CLASSIFY` giữ trên staging.
- Chạy lại với model `ag/gemini-4-hydrogen-high` (provider `antiyoupass`), cùng 9 lỗi seed, Mongo staging, Redis local, webhook Lark thật (`ERROR_TRACKING__BACKEND__LARK_CRITICAL_WEBHOOK_URL`):
  - Lần 1: 1 lô AI, 12,2s, 2828 token vào, 1624 token ra → 4 pattern: `misa_issue_vat_invoice_500` critical 95%, `payos_create_link_timeout` critical 90%, `writing_ai_decode_json_error` error 85%, `smtp_welcome_email_timeout` warning 75%; gửi 1 tin Lark thật gồm 2 pattern critical; thoát mã 0. PayOS timeout lần này chấm `critical`, các lượt thử trước chấm `error` 75–80%.
  - Lần 2 (thêm 1 lỗi SMTP "account suspended for sending spam", 1 lỗi writing): cả 2 gán thẳng theo fingerprint; chỉ pattern email (75%, dưới ngưỡng) được đánh giá lại → `error` 90%, 4,4s; pattern writing (85%) không bị hỏi lại, lỗi mới lấy level `error` của pattern.
  - Lần 3 không có dữ liệu mới → không gọi AI, không gửi Lark.
  - Dữ liệu test đã xoá (11 lỗi, 4 pattern, 11 user).

## Ngoài phạm vi

- Logger mặc định mức Warn khi `ENVIRONMENT` khác `STAG` (`pkg/logger`): trên production, dòng tổng kết `error_tracking.classify.done` và `ai.call.ok` chỉ hiện khi đặt `LOG_LEVEL=info`.
- `pkg/httpclient` tự thử lại khi Lark trả lỗi (3 lần với status 500); nếu Lark đã nhận tin nhưng trả chậm quá timeout thì tin có thể bị gửi lặp. Có từ trước.
- `.env` local của app-api: dòng 6 có `&` không nằm trong nháy nên `source .env` dừng giữa chừng; thiếu `MISA_INVOICE__IELTS_84_ACCOUNT__*` làm `NewService` crash khi chạy cron local.

- CronJob `classify_errors` cho staging: chưa cần, manifest chỉ có ở `provision/k8s/production/` (người dùng chốt).
- Level của lỗi timeout khi tạo link PayOS dao động giữa `error` và `critical` với `ag/gemini-4-hydrogen-high`: theo dõi tin Lark những lần chạy đầu, nhiều hơn cần thì thêm hướng dẫn vào system prompt của `ERROR_CLASSIFY` (người dùng chốt).
- `processCallback` (`payment.go`, khoảng dòng 241–249): lỗi `orderRepo.UpdateOrder` bị ghi đè bởi `err` của `UpdateRegistrationAfterPayment`/`SendZNS...`; đơn đăng ký cập nhật đơn sang paid lỗi mà 2 bước sau thành công thì không báo gì và vẫn cấp quyền lợi. Có từ trước.
- `CreateOrder` (`booking.go`): goroutine cập nhật voucher gán vào biến `err` bên ngoài trong khi luồng chính dùng lại `err` (data race), goroutine không recover. Có từ trước.
- Tag `discount_code` là chuỗi người dùng nhập (đã cắt 200 ký tự, chặn mention trên Lark); CRM có escape khi hiển thị không chưa kiểm (phía FE).
- `vocab_ai.go` (`getPromptVocabData`): `fmt.Println(resp.StatusCode)` chạy trước khi kiểm `err`, `resp` nil thì panic. Có từ trước.
- `pronunciation_service.go`: truyền `req.AudioURL` vào tham số `fileID` của wrapper speaking, tag `file_id` chứa URL. Có từ trước.
- `CreateOrder`/`EstimateOrder`: lỗi "user ID mismatch" trả nguyên id của chủ đơn đăng ký khác trong `error_detail` của API cho client. Có từ trước.
- Log `error_tracking.backend.write_failed`/`dropped` không có lỗi gốc và tags; callback trùng vẫn log mức Error thay vì Warn. Có từ trước.
- Agent AI đọc source code để đánh giá lỗi: cải tiến sau, khi có hướng mang source theo binary (`go:embed` ở `main.go` hoặc sửa `Dockerfile`) và mở rộng `OpenRouterRepo` cho tool calling.

## Đợt 2 — ReportError ở payment / invoice

### Tiến độ đợt 2

Repo/nhánh: app-api @ `feat/1770-classify-backend-errors`, base `e0b87ad3a`

- [x] 1. Xác định phạm vi (checklist YP-1770: "Đợt 2: thêm ReportError ở payment / invoice")
- [x] 2. Đọc ngữ cảnh (54 lời gọi `sendLarkAlertPayment` trong `payment.go`, `booking.go`, `invoice.go`)
- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — 4 nhóm + 1 lượt kiểm lại, đã xử lý hết
- [x] 6. Test — gọi thật callback, MakePayment, CreateOrder ở local với staging; tin Lark giữ nguyên, lỗi ghi đúng, giới hạn 20/phút hoạt động; cron phân loại đúng
- [x] 7. Chốt — chưa commit, chờ người dùng

### Plan đợt 2

**Phạm vi** (theo task và technical design)
- Mỗi chỗ đang báo **lỗi** lên Lark qua `sendLarkAlertPayment` ghi thêm lỗi vào error tracking (`ReportError`); tin Lark cũ giữ nguyên nội dung, chạy song song — từ task.
- Tin thông tin không gọi `ReportError` — từ task.
- Message cố định không chứa id, id chuyển vào tags — từ technical design.

**Cách làm**
- Thêm 1 helper trong `payment.go`, vd `alertPaymentError(ctx, prefix, feature, message string, err error, tags map[string]string)`: gửi Lark đúng như cũ (`prefix message: err`) rồi gọi `ReportError` với `Message = message`, `Err = err`, `Tags = tags`. Mỗi chỗ báo lỗi đổi từ `sendLarkAlertPayment(...)` sang helper này, 1 dòng/chỗ. Đợt 5 bỏ Lark cũ thì chỉ sửa trong helper.
  - Không đặt `ReportError` trong `sendLarkAlertPayment`: hàm đó chỉ nhận chuỗi đã ghép sẵn id và lỗi, không tách được message cố định, lỗi gốc và tags → mỗi lần lỗi ra 1 fingerprint riêng.
  - Thêm 1 hàm nội bộ cho `ReportError` bỏ qua thêm 1 khung khi lấy chuỗi hàm gọi, để hàm gây lỗi là hàm gọi helper (vd `MakePayment`), không phải helper.
- Feature: `payment` (`payment.go`, `booking.go`), `invoice` (`invoice.go`).
- Tags (chỉ id, không dữ liệu cá nhân): `order_id`, `user_id`, `payment_profile_id`, `item_id`, `item_type`, `discount_code`, `admin_id`, `payment_transaction_id` tuỳ chỗ có sẵn.
- Panic (`MakePayment`, `processCallback`, `CreateOrder`): `Err` = giá trị panic, message `"<hàm> panicked"`.

**Phân loại 54 chỗ gọi**

| Nhóm | Chỗ gọi | Xử lý |
| --- | --- | --- |
| Lỗi hệ thống / DB / dịch vụ ngoài | `MakePayment` (5), `processCallback` (lấy payment profile lỗi và các chỗ sau khi chữ ký hợp lệ, gồm lệch số tiền), `UpdateRegistrationAfterPayment` (2), `SendZNSAndCreateActivityLogAfterPayment` (1), `CreateOrder` (16, trừ 3 chỗ kiểm tra đầu vào), `BackdoorCallbackOrder` dòng 396, 423 | Đổi sang helper (lỗi + Lark) |
| Dữ liệu đơn bất thường khi admin callback | `BackdoorCallbackOrder` dòng 410 (không có payment profile), 415 (không có item) | Đổi sang helper |
| Tin thông tin | `payment.go:428` (admin callback thành công), `payment.go:406` (đơn đã thanh toán), `invoice.go:98` (retry hoá đơn thành công) | Giữ Lark như cũ |
| Kiểm tra đơn khi tạo | `booking.go:560, 564, 575` (số tiền nhỏ hơn mức tối thiểu / lớn hơn số còn lại / lệch giá) | Đổi sang helper |
| MISA lỗi, đang retry | `invoice.go:83` (số hoá đơn không liên tục) | Đổi sang helper, feature `invoice` |
| Callback trùng | `payment.go:172` (PayOS gọi lại cho đơn đã `paid`) | Giữ Lark như cũ |
| Callback chưa xác thực | `processCallback` trước khi chữ ký hợp lệ: lấy đơn lỗi, đơn không có payment profile, sai chữ ký | Chỉ Lark và log `payment.callback.rejected` (Warn, `order_id`, `provider`, `amount`, `reason`): route public, người ngoài gửi callback giả được nên không ghi error tracking. Lấy payment profile lỗi vẫn ghi error tracking: profile lấy theo đơn trong DB, callback giả không gây ra được |

**Thay đổi**
- `app-api/internal/services/payment.go` — service — helper mới, đổi các chỗ gọi.
- `app-api/internal/services/booking.go`, `internal/services/invoice.go` — service — đổi các chỗ gọi.
- `app-api/internal/services/error_tracking_backend.go` — service — hàm nội bộ nhận số khung cần bỏ qua.
- `app-api/common/const.go` — hằng feature `payment`, `invoice` và các message cố định.

**Cách test**
- Môi trường: local (binary build từ nhánh), Postgres staging chỉ đọc, Mongo staging `mg-youpass`; token lấy theo login app-api staging.
- `go build ./...`, test các package error tracking.
- Gọi thật vài endpoint với đầu vào lỗi sớm, không tạo dữ liệu (vd `MakePayment` với order không tồn tại, `CreateOrder` với item không tồn tại): kiểm tin Lark payment không đổi nội dung, lỗi có trong `error_events` với message cố định, tags, chuỗi hàm gọi bắt đầu ở hàm nghiệp vụ.
- Chạy cron `classify_errors` local để xem nhóm lỗi payment được phân loại; xoá lỗi test sau khi xong.

**Câu hỏi mở**
- Nhánh → làm tiếp trên `feat/1770-classify-backend-errors`.
- `payment.go:172` callback trùng từ PayOS → không ghi, là hành vi bình thường của webhook retry.
- `booking.go:560, 564, 575` kiểm tra đơn khi tạo → ghi cả 3, AI chấm level.
- `invoice.go:83` MISA lỗi số hoá đơn không liên tục, đang retry → ghi, để thống kê tần suất MISA lỗi.
- Lỗi tạo hoá đơn từ `payment.go:727` (`publishInvoiceWithLock` gọi ngoài luồng callback) hiện không báo Lark: ngoài phạm vi đợt 2, chỉ ghi lại.

### Kết quả test đợt 2

- `go build ./...`, gofmt và `go vet` trên file sửa, test các package error tracking → qua.
- App local (binary build từ nhánh) nối Postgres staging, Mongo staging `mg-youpass`, token login app-api staging; webhook Lark payment và critical trỏ về server giả local để giữ nội dung tin và không gửi vào group thật:
  - 25 callback PayOS giả cho đơn 990000001 không tồn tại → 25 tin Lark payment nội dung như cũ; error tracking ghi đúng 20 lỗi "get order failed: order_not_found" (5 lỗi bị chặn, log `error_tracking.backend.dropped fingerprint_rate_limited`), hàm đầu chuỗi `processCallback`, tag `order_id`.
  - `MakePayment` đơn 990000002 → 1 tin Lark như cũ (giữ cả dấu `[` của bản cũ), 1 lỗi "get order failed", hàm `MakePayment`, fingerprint khác với lỗi trong `processCallback`.
  - `CreateOrder` lớp 990000003 → 1 tin Lark như cũ, 1 lỗi "estimate order failed: item_not_found", tags `user_id`, `item_id`, `item_type`, `discount_code`.
  - Cron `classify_errors` (`ag/gemini-4-hydrogen-high`, 14,3s) → 3 pattern: `payment_webhook_order_not_found` critical 80%, `make_payment_order_not_found` error 75%, `create_order_item_not_found` error 75%; 1 tin Lark critical (server giả) có lỗi gần nhất, chuỗi hàm gọi `processCallback` → `Webhook` → handler, tag `order_id`.
- AI chấm critical cho 20 callback giả vì số lần cao: giới hạn theo fingerprint giữ số lần tối đa 20/phút nhưng chưa chặn được việc callback giả kéo pattern lên critical và gửi 1 tin Lark critical mỗi lần cron chạy. Người dùng chốt: để theo dõi.
- Dữ liệu test đã xoá (22 lỗi, 3 pattern, 1 user); server local và server Lark giả đã tắt; file tạm đã xoá.
- Che UUID: `CreateOrder` với `ref_id` là đơn đăng ký 1597 của user khác → error tracking ghi `estimate order failed: user ID mismatch: [id] != [id]`, id người dùng chỉ ở trường `user_id` và tags; tin Lark giữ nguyên. Bản ghi test đã xoá.

### Review đợt 2

4 nhóm (logic, bảo mật, logging, chất lượng-quy ước), phát hiện đã kiểm với code:

- Đã sửa theo quyết định của người dùng:
  - Route PayOS callback public, chưa kiểm chữ ký đã lấy đơn → callback giả đẩy được hàng loạt lỗi vào error tracking. Các lỗi trước khi chữ ký hợp lệ chỉ gửi Lark và log `payment.callback.rejected`, không ghi error tracking. Ngoài ra `reportError` giới hạn mỗi fingerprint 20 lỗi/phút mỗi process, phần vượt bỏ và log `error_tracking.backend.dropped` (`reason=fingerprint_rate_limited`). Fingerprint là 1 loại lỗi cụ thể tại 1 hàm (feature + message cố định + hàm), nhỏ hơn pattern.
  - `BackdoorCallbackOrder` chỗ "admin callback failed" chỉ gửi Lark: lỗi cụ thể đã được `processCallback` ghi kèm `admin_id`, tránh 1 sự cố thành 2 nhóm.
  - `SendZNSAndCreateActivityLogAfterPayment` chỗ đọc đơn đăng ký lỗi chỉ gửi Lark; `processCallback` ghi lỗi "send ZNS" 1 lần với `order_id`, `user_id`.
  - `UpdateRegistrationAfterPayment` thêm tham số `errorTags`: `processCallback` truyền `order_id`, `user_id` (Lark cũ có order id qua prefix), handler CRM truyền `nil`. Logic tính tiền không đổi.
  - Che UUID trong message lỗi (`[id]`), vd lỗi có sẵn "user ID mismatch: <id> != <id>" của `EstimateOrder`, để id người dùng không đi vào message gửi AI.
- Đã sửa: `CreateOrder` gắn `order_id` vào tags sau khi tạo đơn; chuỗi format mới và giá trị thay thế khi che dữ liệu đưa vào `common/const.go`; mỗi hàm tạo 1 `ErrorReport` gốc (feature + tags), helper nhận thêm message và lỗi, mỗi dòng gọi ngắn lại; đổi tên `ErrorMsgInvoiceCreateForPayment`, `ErrorMsgPaymentNoItems`; bỏ `fmt.Sprint` quanh giá trị đã là string.
- Giữ theo quyết định trước: ghi lỗi ở `invoice.go` MISA đang retry và 3 chỗ kiểm tra đơn khi tạo (reviewer đề xuất bỏ).
- Bỏ: lo `skip=3` lệch khi Go inline hàm nhỏ — từ Go 1.21 `runtime.Callers` tính cả khung inline.

## Đợt 3–4 — ghi lỗi ở writing / speaking / onboarding, lỗi cron và phần còn lại

### Tiến độ đợt 3–4

Repo/nhánh: app-api @ `feat/1770-classify-backend-errors`, base `1d1aa0ea1`

- [x] 1. Xác định phạm vi (checklist YP-1770: đợt 3, đợt 4)
- [x] 2. Đọc ngữ cảnh (khoảng 250 chỗ gọi, qua khoảng 16 wrapper và vài chỗ gọi Lark trực tiếp)
- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — 4 nhóm + 1 lượt kiểm lại, đã xử lý hết
- [x] 6. Test — gọi thật các wrapper với Mongo staging, Lark giả; cắt nội dung, bỏ qua retry/tin dự kiến, tags đúng
- [x] 7. Chốt — chưa commit, chờ người dùng

### Plan đợt 3–4

**Phạm vi** (theo task và technical design)
- Đợt 3: writing (`SendSimpleLarkNotification` kênh WritingV2, gọi trực tiếp trong `writing_ai.go`, `dashboard.go`, `quiz.go`, `vocab*.go`), speaking (`sendLarkNotificationForSpeaking(V2)`, `sendNotiWhenPanicNotRecover`), onboarding (`notifyOnboardingLark*`, `notifyFitCheckLarkFailure`) — từ task.
- Đợt 4: lỗi cron (`daily_transition` `notifyLark`, `notifyForceVerifyUsersJobError`, `notifyReservedReEnrollExpiryJobError`, `pronunciation_dictionary`, `external_quiz_sync`, xoá file `directus_files`, lỗi hệ thống `pancake_sync`), `email.go`, `subscription.go`, `week0_enroll.go`, `SendAdsEventTrackingAlert`, `user_profile.go` recording hết hạn — từ task.
- Giữ Lark như cũ, không ghi lỗi: comment, review real exam, xếp phòng, sĩ số phòng, đối soát, summary pancake sync, `POST /v1/notifications/lark`, tin SKIPPED/DONE của `daily_transition` — từ technical design.
- Tin Lark giữ nguyên nội dung, chạy song song.

**Cách làm — 2 phương án**

| | A. Từng chỗ gọi (như đợt 2) | B. Trong wrapper (đề xuất) |
| --- | --- | --- |
| Làm gì | Mỗi chỗ gọi đổi sang helper, có message cố định riêng (hằng trong `const.go`) + lỗi gốc + tags | Ghi lỗi ngay trong ~16 wrapper và vài chỗ gọi trực tiếp; message lấy từ nội dung tin Lark (bỏ phần prefix), tags lấy từ tham số wrapper (`answer_id`, `file_id`, `user_id`, `survey_answer_id`, `job`...); chỗ tin thông tin đổi sang gọi chỉ gửi Lark |
| Số chỗ sửa | ~250 chỗ gọi, ~200 hằng message mới | ~16 wrapper + ~15 chỗ gọi trực tiếp + vài chỗ tin thông tin |
| Fingerprint | Ổn định: 1 chỗ gọi = 1 fingerprint | Message có chứa lỗi gốc; số, UUID, hex được chuẩn hoá khi tính fingerprint, nhưng 1 chỗ gọi có thể ra vài fingerprint nếu lỗi gốc khác nhau (vd timeout vs 500). AI gom các fingerprint cùng nguyên nhân vào 1 pattern; giới hạn 20 lỗi/phút vẫn theo từng fingerprint |
| Hàm gây lỗi | Đúng hàm nghiệp vụ | Đúng hàm nghiệp vụ (wrapper gọi thẳng `reportError`, cùng độ sâu với helper đợt 2) |
| Rủi ro | Diff rất lớn, dễ sót/nhầm khi chép tay, review lâu | Ít đụng code nghiệp vụ; message kém gọn hơn |

**Feature**: `writing_ai`, `vocab_ai`, `speaking_ai`, `onboarding`, `cron` (tag `job`), `email`, `subscription`, `class_enrollment`, `ads_tracking`, `recording`.

**Thay đổi** (theo phương án B)
- `internal/services/lark.go` — `SendSimpleLarkNotification` ghi lỗi theo kênh (WritingV2 → `writing_ai`); kênh Onboarding do các helper onboarding tự ghi.
- `internal/services/speaking_ai.go`, `speaking_ai_yp.go` — `sendLarkNotificationForSpeaking(V2)`, `sendNotiWhenPanicNotRecover`.
- `internal/services/onboarding_ai.go`, `survey.go` — các helper `notifyOnboardingLark*`, `notifyFitCheckLarkFailure`.
- `internal/services/daily_transition.go`, `force_verify_users_job.go`, `reserved_reenroll_expiry_job.go`, `pronunciation_dictionary.go`, `external_quiz_sync.go`, `directus_files.go`, `internal/jobs/pancake_sync.go` — lỗi cron.
- `internal/services/writing_ai.go`, `vocab_ai.go`, `vocab.go`, `quiz.go`, `email.go`, `subscription.go`, `week0_enroll.go`, `ads_event_tracking.go`, `user_profile.go` — chỗ gọi Lark trực tiếp.
- `common/const.go` — feature, khoá tag, tên job.
- `common/utils.go` — `ContainsAnySubstring` (hàm thuần, dùng để bỏ qua tin retry/tin dự kiến theo dấu đánh dấu).
- `internal/services/error_tracking_backend.go` — `errorMessageHead`, `errorHead` (giữ phần đầu do code viết của tin Lark/lỗi).

**Cách test**
- `go build ./...`, test các package error tracking.
- Gọi thật ở local với staging các đường lỗi sớm, không tạo dữ liệu (vd chấm writing/speaking với answer không tồn tại nếu có endpoint), webhook Lark trỏ về server giả; chạy 1 lệnh cron với điều kiện lỗi an toàn nếu có. Kiểm tin Lark giữ nguyên, lỗi ghi đúng feature, tags, hàm gây lỗi; chạy `classify_errors`; xoá dữ liệu test.

**Câu hỏi mở**
- Phương án → B, ghi lỗi trong wrapper (người dùng chốt).
- Message của speaking và WritingV2 → chỉ giữ phần đầu do code viết (`errorMessageHead`, cắt tại dấu phân cách đầu tiên trong `ErrorMessageDetailMarkers`), bỏ chi tiết lỗi/body provider và prompting vì có thể chứa transcript bài nói hoặc bài viết học viên; chi tiết vẫn có trong Lark và log (người dùng chốt).
- Lượt retry → chỉ ghi lỗi cuối: tin speaking "Take ...", retry của quiz prompting, vocab prompting, onboarding "attempt i/n" chỉ gửi Lark (người dùng chốt).
- Tin kết quả dự kiến → chỉ Lark, không ghi: writing "falling back to default prompt", speaking "Invalid recording length", "Recording request expired" (người dùng chốt).

### Kết quả test đợt 3–4

- `go build ./...`, gofmt và `go vet` trên file sửa, test các package `services`, `repositories`, `jobs` → qua, trừ `TestCountCorrectAnswersByQuestionAndNodeScore` (lộ trình học, lỗi có từ trước).
- Kiểm `errorMessageHead` và dấu bỏ qua trên 11 mẫu tin thật (JSON SpeechSuper, body có "Take a look", "Hàm: lỗi", PR Extract, pronunciation `err=`, Deepgram, ads retry, fallback prompt) → cắt và bỏ qua đúng.
- Luồng writing/speaking/onboarding chạy theo event, lỗi cron cần DB/dịch vụ ngoài hỏng nên không gọi API để ép lỗi an toàn được; gọi thẳng các wrapper bằng file test tạm với Service nối Mongo staging, webhook Lark về server giả: 8 tin Lark gửi đủ, nội dung như cũ; error tracking ghi 5 lỗi, bỏ qua tin retry "Take", fallback prompt, ads "in retry time"; message không còn nội dung học viên (bài viết, transcript giả lập đều bị cắt, JSON thuần thành "error without description"); tags `answer_id`, `file_id`, `user_id`, `survey_answer_id`, `progress_id`, `job=retry_transition`, `plan_id`, `phase` đúng; hàm gây lỗi là hàm gọi wrapper.
- Chưa test bằng file test tạm: `sendWeek0EnrollAlert` (cần thêm field Service), các chỗ gọi trực tiếp email, subscription, pronunciation dictionary, directus cleanup, pancake, external quiz sync, force verify, reserved re-enroll — dùng chung helper/wrapper đã chạy thật, được review đối chiếu.
- Dữ liệu test đã xoá (5 lỗi), server Lark giả đã tắt, file tạm đã xoá.

### Review đợt 3–4

4 nhóm (logic, bảo mật, logging, chất lượng-quy ước), phát hiện đã kiểm với code:

- Đã sửa theo quyết định của người dùng: message speaking/WritingV2 chỉ giữ phần code viết (body provider có thể chứa transcript, body prompting có thể chứa bài viết; đồng thời body làm mỗi lần lỗi ra 1 fingerprint mới); lượt retry không ghi; tin kết quả dự kiến không ghi.
- Đã sửa: `daily_transition` mỗi plan lỗi chỉ ghi 1 lần trong `notifyTransitionError` (message "phase %d failed", tags `job` đúng job đang chạy, `plan_id`, `phase`), tin "plan FAILED" tầng ngoài chỉ gửi Lark; pancake ghi lỗi tại chính chỗ gọi để hàm gây lỗi đúng; enroll W0 và external quiz sync ghi trước bước kiểm webhook rỗng, hàm gây lỗi đúng; external quiz sync chỉ ghi khi có request lỗi, kèm vài dòng lỗi đầu; WritingV2 thêm tag `answer_id` từ "[Answer N]"; tin "Step FAILED - AI Processing Error" của `dashboard.go` dùng message cố định + tag `step`, không ghi text lỗi AI; đổi tên hằng theo mẫu `ErrorMsg<Feature><Hành động>`, bỏ hằng thừa, gộp `ErrorReport` lặp ở `directus_files`, thống nhất tag `step` cho onboarding.
- Lượt kiểm lại: lỗi SpeechSuper là JSON thuần không có dấu phân cách nên body lọt qua; dấu bỏ qua "Take " so trên cả chuỗi có thể bỏ nhầm lỗi cuối; retry onboarding PR Extract và ads vẫn bị ghi; body prompting lọt vào `Err` của onboarding band score; tin dạng "Hàm: lỗi" bị cắt mất nghĩa; panic của worker practice plan không được ghi. Đã sửa: cắt thêm tại `{`, `last_error=`, `error=`, `err=`, ` - http status`, bỏ qua tiền tố dạng tên hàm trước `: `; message rỗng sau khi cắt thành "error without description"; dấu bỏ qua so trên phần đầu đã cắt; thêm dấu bỏ qua "attempt " (speaking), "in retry time" (ads), tin bọc ngoài của writing/speaking ("Failed to handle writing AI", "Failed to process retry writing self practice", "Failed to get prompting data"); `Err` của onboarding chỉ giữ phần đầu; `notifyCronError` dùng message cố định "list plans failed" + `Err`; panic của worker practice plan ghi "plan transition panicked".
- Ghi lại: panic speaking (`sendNotiWhenPanicNotRecover`) không có `answer_id`; tin PR Extract của onboarding đi qua wrapper speaking nên mang feature `speaking_ai`; `dashboard.go` các tin `prepareReviewProgressForUpgrade` in `reviewID` dưới nhãn "Answer" nên tag `answer_id` là review id (có từ trước); `writing_ai.go` "Processing failed" ở tầng handler có thể ghi trùng lỗi đã ghi bên trong (giữ vì đây cũng là chỗ duy nhất báo lỗi lấy lock).

## Nhật ký

- 2026-11-22 — bước 1→3 — đọc task, quy ước repo, lập plan đợt 1 — làm lại: bỏ phần AI đọc code khỏi đợt 1 (người dùng muốn giữ phạm vi gọn, cải tiến sau); chạy thử OpenRouter bị hoãn vì local chưa có key.
- 2026-11-23 — bước 3→4 — code đợt 1, build và test package error tracking qua — làm lại: lỗi không gọi được AI thì không hiện trên CRM, cron sau lấy lại cả lỗi `pending` và `failed`, không giới hạn số lần thử, không dùng model dự phòng (người dùng chốt).
- 2026-11-23 — bước 4→5 — review 5 nhóm, sửa các phát hiện đã xác nhận, viết lại cron phân loại — làm lại: người dùng chọn nâng level pattern khi AI chấm nhóm mới cao hơn, sửa hàm Lark dùng chung trả lỗi khi status khác 200, giữ log Info.
- 2026-11-23 — bước 5→6 — review lượt 2, sửa phát hiện, chạy cron local 7 lượt với Mongo staging, dọn dữ liệu test — làm lại: người dùng chọn lỗi lấy level cao hơn giữa AI và pattern, tăng `max_tokens` lên 16000 và ưu tiên nhóm chưa gửi AI; chờ người dùng mở Docker cho Redis local.
- 2026-11-23 — bước 6 — đổi provider AI của `ERROR_CLASSIFY` sang AntiYouPass `cc/claude-sonnet-5` theo người dùng (tham khảo các dòng cấu hình `cc/` trên staging); code đã hỗ trợ sẵn provider này, chỉ sửa script SQL — làm lại: không.
- 2026-11-24 — bước 6 — đổi cách gọi AI sang Claude CLI bằng `CLAUDE_CODE_OAUTH_TOKEN` (thêm `pkg/claudecli`, Dockerfile cài CLI, biến trống trong `.env` và `env.staging`), review lượt 3 và sửa phát hiện, build và test package qua; dừng chờ người dùng điền token — làm lại: người dùng chọn chưa build thử image Docker ở local.
- 2026-11-25 — bước 6→4 — đổi cách gọi AI sang yp-router theo người dùng: gỡ `pkg/claudecli` và phần cài CLI trong Dockerfile, thêm config `yp_router` đọc `MIGRATE_YOUR_API_OPENROUTER`/`MIGRATE_BASE_URL_OPENROUTER`, dùng lại `OpenRouterRepo`; gọi thử bị 401 vì URL local là openrouter.ai — làm lại: người dùng chọn config riêng, gỡ hết Claude CLI, không thêm biến Deepgram.
- 2026-11-25 — bước 4→6 — người dùng đổi tên biến sang `OPENROUTER__API_KEY`/`OPENROUTER__BASE_URL`: bỏ config `yp_router`, cron dùng config `openrouter` có sẵn; gọi thử yp-router qua được với `ag/claude-sonnet-4-6`, gateway không có Sonnet 5; dừng chờ người dùng chọn model — làm lại: không.
- 2026-11-25 — bước 6 — người dùng chọn model `ag/claude-sonnet-4-6`, đã sửa script SQL; dừng chờ người dùng cho phép chạy script trên Postgres staging — làm lại: không.
- 2026-11-25 — bước 6 — chạy script `ERROR_CLASSIFY` trên Postgres staging theo người dùng, test cron gọi AI thật 3 lượt (phân loại, gửi Lark, đánh giá lại, chạy lại), dọn dữ liệu test — làm lại: không.
- 2026-11-25 — bước 6 — theo người dùng: bỏ tầng `backend` trong config (`error_tracking.classify.*`), đổi tin Lark critical sang dạng gạch đầu dòng từng mục, thêm lý do của AI — làm lại: tin Lark cũ khó đọc (người dùng gửi ảnh tin test).
- 2026-11-25 — bước 7 — merge `feature/tracking-log-error-system` (commit bd572297e: quyền Operator, thang 4 level, gửi Lark lỗi FE critical): theo tên config webhook `error_tracking.backend.*` và cách đổi `fatal` thành `critical` của nhánh đó, gộp 2 luồng gửi Lark vào 1 hàm dựng tin dạng gạch đầu dòng (thêm "Lý do gửi", "Trang" cho lỗi FE); build, test error tracking qua — làm lại: không.
- 2026-11-25 — bước 7 — người dùng đổi key sang `ANTIYOUPASS__API_KEY`: đổi provider cron, script và dòng 1432 trên staging sang `antiyoupass`; dò model Sonnet 5 trên gateway không có, giữ `ag/claude-sonnet-4-6`, gọi thật 3 lượt đạt — làm lại: không.
- 2026-11-25 — bước 7 — Sonnet 4.6 trên AntiYouPass chập chờn (4/8 lượt bị từ chối), so 5 model Gemini 4 với Sonnet 4.6; người dùng chọn `ag/gemini-4-hydrogen-high`, đã sửa script SQL và dòng 1432 trên staging — làm lại: không.
- 2026-11-25 — bước 7 — chạy lại cron trên staging với `ag/gemini-4-hydrogen-high` 3 lượt (phân loại, gửi Lark, đánh giá lại, chạy lại) đạt, dọn dữ liệu test — làm lại: không.
- 2026-11-25 — bước 7 — tin Lark thay "Lỗi mẫu" bằng chi tiết lần lỗi gần nhất (thời điểm, nội dung, 3 hàm gọi, tags) cho cả lỗi backend và lỗi FE; kiểm aggregate trên Mongo staging, test qua — làm lại: người dùng muốn tin có đủ thông tin để xử lý, không chỉ 1 dòng lỗi mẫu.
- 2026-11-25 — bước 7 — seed 9 lỗi, chạy cron với `ag/gemini-4-hydrogen-high` để xem tin Lark định dạng mới: 1 lượt AI 14,2s, 4 pattern (MISA 500 critical 95%, PayOS timeout critical 80%, writing AI error 85%, SMTP warning 70%), gửi 1 tin thật gồm 2 pattern critical; dọn dữ liệu test (9 lỗi, 4 pattern, 9 user) — làm lại: không.
- 2026-11-25 — bước 7 — commit merge nhánh gốc (e0b87ad3a), nhánh gốc không có commit mới; merge vào staging conflict `cmd/root.go` (giữ cả `syncPronunciationDictionaryCmd` và `classifyErrorsCmd`, không lặp flag `externalQuizSyncCmd`) và `common/const.go` (giữ cả 2 khối hằng); build, test qua, push nhánh task và staging (914e52363) — làm lại: không.
- 2026-11-25 — bước 7 — cập nhật technical design trên You-ra theo hiện trạng (AntiYouPass/Gemini, config `error_tracking.classify`, định dạng tin Lark, luồng lỗi FE, mục cần Mr. Trưởng làm), chốt task — làm lại: không.
- 2026-11-25 — sau bước 7 — người dùng chốt: AI đọc source code để cải tiến sau, chưa cần CronJob cho staging, env AntiYouPass và webhook Lark đã có trên staging, theo dõi level lỗi PayOS qua tin Lark — làm lại: không.
- 2026-11-25 — đợt 2 bước 1→3 — rà 54 chỗ gọi `sendLarkAlertPayment`, lập plan đợt 2, chờ người dùng duyệt — làm lại: không.
- 2026-11-25 — đợt 2 bước 3 — người dùng chốt câu hỏi mở: tiếp nhánh 1770, không ghi callback trùng, ghi 3 chỗ kiểm tra đơn và chỗ MISA retry; chờ duyệt plan — làm lại: không.
- 2026-11-26 — đợt 2 bước 4→5 — code 50 chỗ, review 4 nhóm, người dùng chốt: giới hạn 20 lỗi/phút mỗi fingerprint, backdoor và ZNS chỉ Lark, thêm tags cho UpdateRegistration, che UUID; sửa xong, build và test qua — làm lại: người dùng hỏi rõ fingerprint khác pattern và ý nghĩa 2 hàm sau thanh toán trước khi chọn.
- 2026-11-26 — đợt 2 bước 5→6 — sửa phát hiện kiểm lại (quota chỉ trừ khi có slot ghi, đếm drop theo lý do), test gọi thật local với staging và chạy cron, dọn dữ liệu test — làm lại: không.
- 2026-11-26 — đợt 2 bước 7 — chốt doc task, lưu snapshot cho retro; chưa commit — làm lại: không.
- 2026-11-26 — sau đợt 2 bước 7 — người dùng chốt để theo dõi việc callback giả kéo pattern `payment_webhook_order_not_found` lên critical — làm lại: không.
- 2026-11-26 — sau đợt 2 — commit, push đợt 2 (1d1aa0ea1), merge vào staging (a823684f9, truyền nil cho chỗ gọi `UpdateRegistrationAfterPayment` trong `MockWebhook` chỉ có trên staging), cập nhật mô tả và checklist YP-1770, gọi thật kiểm che UUID — làm lại: không.
- 2026-11-26 — đợt 3–4 bước 1→3 — rà khoảng 250 chỗ gọi, lập plan 2 phương án, chờ người dùng chọn — làm lại: không.
- 2026-11-26 — đợt 3–4 bước 3 — người dùng chọn phương án B (ghi lỗi trong wrapper) — làm lại: không.
- 2026-11-26 — đợt 3–4 bước 4→5 — code theo phương án B, review 4 nhóm (bảo mật báo body provider/prompting có thể đưa transcript, bài viết vào AI); người dùng chốt: chỉ giữ phần code viết, retry chỉ ghi lỗi cuối, tin dự kiến chỉ Lark; sửa xong, build và test qua — làm lại: hướng B lấy nguyên tin Lark làm message không an toàn với speaking/writing.
- 2026-11-26 — đợt 3–4 bước 5→6 — sửa phát hiện lượt kiểm lại, gọi thật các wrapper với Mongo staging, dọn dữ liệu test; chưa commit — làm lại: không.
- 2026-11-26 — đợt 3–4 bước 7 — chốt doc task, lưu snapshot cho retro — làm lại: không.
- 2026-11-26 — đợt 3–4 sau bước 7 — theo người dùng: tính phần đầu message 1 lần ở 3 wrapper, chuyển `containsAny` sang `pkg/utils` thành `utils.ContainsAny`; giữ helper `sendLarkError` cho các chỗ gọi Lark trực tiếp; build, test qua — làm lại: không.
- 2026-11-26 — đợt 3–4 — chuyển `ContainsAny` từ `pkg/utils/base.go` sang `common/utils.go` theo người dùng — làm lại: người dùng muốn hàm tiện ích nằm ở `common/utils.go`.
- 2026-11-26 — đợt 3–4 — commit, push (a51ed08ac), nhánh gốc không có commit mới; merge vào staging (5a1d01726) conflict `common/utils.go` (giữ cả `GoSafe` của staging và `ContainsAnySubstring`), `internal/jobs/pancake_sync.go` (theo staging bỏ 2 dòng log, giữ `ReportError`), `internal/services/writing_ai.go` (theo staging: đoạn cập nhật review khi lỗi đã viết lại, không còn gửi Lark nên không ghi lỗi); build, test qua; tick đợt 3, 4 trên YP-1770 — làm lại: không.
- 2026-11-30 — sau đợt 3–4 — kiểm nhánh gốc (không có commit mới), cập nhật technical design, mô tả YP-1770, viết API design và release plan trên You-ra cho cả YP-1770 và YP-1557 — làm lại: không.
- 2026-12-02 — sửa theo review bot trên PR #3086 (#1–#7, #11), tự review — người dùng chọn: lỗi callback PayOS trước khi chữ ký hợp lệ chỉ gửi Lark và log Warn, không ghi error tracking, trừ lỗi lấy payment profile vẫn ghi; #10 không trả lời; bỏ qua các mục nhỏ #13–#22 — làm lại: sửa #3 ban đầu làm mất lỗi lấy khoá writing khỏi error tracking, thêm `redis.ErrAcquireEventLock`.
- 2026-12-02 — commit a75b057dd, merge `feature/tracking-log-error-system` (d017ba96a): conflict `handlers/base.go` (lấy route ingest của base), `jobs/pancake_sync.go` (theo base bỏ log, giữ `ReportError` với `ErrorHead`), `models/error_tracking.go` (gộp `Level`, `Culprit` với các field phân loại); trùng `ErrorTypeBackend` và `backendErrorFingerprint` với API ingest của base → dùng bản của base, fingerprint lỗi app-api không đổi; build, test qua; push, trả lời và resolve 7 thread, comment #8 #9 #11 #12 (#9 chờ PO) — làm lại: không.
- 2026-12-02 — theo người dùng: màn CRM không dùng nữa (giữ code), mọi chức năng chuyển sang You-ra; đổi config link Lark `crm_base_url` → `youra_base_url` (env `ERROR_TRACKING__BACKEND__YOURA_BASE_URL`, đường dẫn `/error-tracking/issues/<id>` trùng route You-ra), không chạy 2 script ACL (You-ra gọi bằng `X-Internal-Secret`); build, test qua; chưa commit — làm lại: không.
- 2026-12-02 — theo người dùng: cron phân loại dùng key AntiYouPass riêng `ERROR_TRACKING__ANTIYOUPASS_API_KEY` (config `error_tracking.antiyoupass_api_key`, field `APIKey` của request AI), trống thì fail `api_key_missing`, không dùng lại `ANTIYOUPASS__API_KEY`; thêm biến vào `env.staging`; build, vet, test qua, env nạp đúng vào config; tự review 1 mục nhỏ đã sửa; commit 9b22f2942, push thẳng `feature/tracking-log-error-system` theo người dùng — làm lại: không.
