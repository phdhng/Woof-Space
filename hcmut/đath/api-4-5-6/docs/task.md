# API mục 4, 5, 6 — social-stream back-end

Làm các API mục 4 (So sánh chủ đề), 5 (Chủ đề theo dõi), 6 (Quản trị nguồn dữ liệu) trong
`social-stream/docs/API_SPEC.md`. Quy ước code: `social-stream/back-end/app-context/`.

## Tiến độ

Task: API_SPEC mục 4, 5, 6 · Repo/nhánh: social-stream @ feat-be/compare-watched-topics-data-sources

- [x] 1. Xác định task
- [x] 2. Đọc ngữ cảnh
- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — 16 phát hiện: sửa 1, 3, 5, 9, 10, 11, 12, 13; 2, 4, 6, 14 người dùng chốt; 7, 15, 16 giữ nguyên
- [x] 6. Test — gọi thật trên Neon, mọi case đạt
- [x] 7. Chốt

## Plan

**Phạm vi** (theo API_SPEC)
- Mục 4: `GET /topics/selectable`, `GET /topics/compare` — từ spec
- Mục 5: `GET/POST /watched-topics`, `PATCH /watched-topics/:id/status`, `DELETE /watched-topics/:id`,
  `GET /watched-topics/activities` — từ spec
- Mục 6: `GET /data-sources/platform-status`, `POST /data-sources/test-connection`, `GET /data-sources`,
  `PATCH /data-sources/:id/status`, `GET /data-sources/logs` — từ spec
- Guard tạm đọc header `x-user-id` cho mục 5 khi chưa có auth — đề xuất thêm, người dùng đã đồng ý
- `back-end/app-context/` (structure, conventions) — người dùng yêu cầu thêm, đã xong

**Quyết định đã chốt**
- Chủ đề theo dõi gắn theo từng người dùng (`user_id`), lấy user qua `@CurrentUser()` đọc `request.user`
  `{ id, role }`. Khi có auth (mục 1) thì thay guard tạm bằng guard JWT.
- Mục 6 chưa giới hạn Admin, thêm guard role khi có auth.
- Response trả dữ liệu thô: thời gian ISO 8601 UTC, ngày trên biểu đồ `YYYY-MM-DD`, chu kỳ tính bằng phút,
  số liệu kiểu number, enum viết thường (`active`, `facebook`). `statusText`, `badgeVariant` trả theo spec.
- `lastUpdate` của chủ đề theo dõi = `updated_at`. Log thu thập hiện số bài từ `posts_collected` hoặc
  `error_message`.
- Migration chạy thẳng DB Neon chính, người dùng báo nhóm trước khi chạy.

**Thay đổi**
- `prisma/schema.prisma` + migration mới — enum `TrackingStatus` (ACTIVE/PAUSED); `sources` thêm `status`
  (mặc định ACTIVE), `crawl_interval_minutes` (mặc định 120); bảng `watched_topics` (user_id, name,
  keywords text[], platforms Platform[], crawl_interval_minutes, status, created_at, updated_at)
- `src/common/` — `current-user.decorator.ts`, guard tạm `x-user-id`
- `src/topic-comparison/` — mục 4 (route `/topics/selectable`, `/topics/compare`, đăng ký trước
  `TopicsModule` để không bị `/topics/:id` bắt)
- `src/watched-topics/` — mục 5, ghi `logs` (`log_type = WATCHED_TOPIC`) khi thêm/đổi trạng thái/xoá
- `src/data-sources/` — mục 6, đọc `sources` + `crawl_runs`
- `app.module.ts` — đăng ký 3 module
- Unit test service cho 3 module, e2e cho route quan trọng

**Cách tính mục 4**
- Bài của chủ đề: `topics → summary_topics → summaries (APPROVED) → summary_sources → source_posts`
- Cửa sổ 7 ngày gần nhất theo `published_at`: posts, comments, interactions (tổng `post_metrics.value`),
  platformBreakdown, dailyTrend
- score: `popularity_score` của `summary_stats` mới nhất; growth: % số bài 7 ngày này so với 7 ngày trước
  (không có bài kỳ trước thì `null`)
- Màu: chọn từ bảng màu cố định theo id chủ đề, ổn định giữa `selectable` và `compare`

**Cách test**
- Môi trường: local (`npm run start:dev`) nối DB Neon chính, `DATABASE_URL` trong `back-end/.env`
- `npm run lint`, `npm test`, `npm run test:e2e`, `npm run build`
- Gọi thật từng endpoint bằng curl (import Postman). Mục 5 cần 1 user có sẵn trong DB để làm `x-user-id`.
  Dữ liệu tạo ra khi test (watched topic, đổi status nguồn) trả về như cũ sau khi test.

**Câu hỏi mở**
- Seed chưa có user — cần tạo 1 user test trên DB chính để test mục 5? → hỏi khi tới bước test
- score của chủ đề → trung bình `popularity_score` (bản thống kê mới nhất của từng bài tổng hợp APPROVED có
  post trong 7 ngày gần nhất)
- Cửa sổ posts/comments/interactions/growth → trượt `[now-7d, now)` so với `[now-14d, now-7d)`; dailyTrend
  theo 7 ngày lịch UTC
- Màu khi so sánh → theo vị trí trong `names`; `selectable` theo thứ tự tên
- `activities` / `lastUpdate` → giữ nghĩa nhật ký thao tác / `updated_at` (xem Ngoài phạm vi)
- `x-user-id` không tồn tại trả 500 → để nguyên, guard chỉ dùng tạm
- Prefix URL → đổi code sang `/api/v1` cho khớp spec (áp dụng cho mọi route, cả health và Swagger)
- Giới hạn `keywords` → chưa đặt, spec không nêu

## Kết quả test

- `npm run lint`, `npx tsc --noEmit`, `npm run build` → qua
- `npm test` → 23/23 qua; `npm run test:e2e` → 17/17 qua (Prisma mock)
- `npm run db:deploy` → áp migration `20261105000000_watched_topics_and_source_status` lên Neon
- Gọi thật trên local (`PORT=3002 node dist/main`, cổng 3001 bị container `back-end-api-1` cũ chiếm) nối Neon,
  user test `jean-test@local.test`:

| Case | Request | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|---|
| 4.1 | `GET /topics/selectable` | mảng {id,name,color} | 200, 1 chủ đề, màu #0284c7 | đạt |
| 4.2 | `GET /topics/compare?names=Giáo dục` | 400 (cần 2–5) | 400 | đạt |
| 4.3 | `GET /topics/compare?names=Giáo dục,Không có` | 404 kèm tên thiếu | 404 "Topics not found: Không có" | đạt |
| 4.4 | `GET /topics/compare?names=[test] So sánh A,[test] So sánh B` (data seed) | A: posts 2, comments 3, interactions 19, score 70 (TB 80 và 60; bỏ stat cũ 10, bỏ summary chỉ có post kỳ trước, bỏ summary PENDING), growth 100; B: 2, 5, 22, 50, growth null; post chung không đếm trùng | đúng từng số; breakdown facebook A1/B2, threads A1; dailyTrend 7 ngày đúng ngày | đạt |
| 4.5 | compare dùng `names` lặp lại, đảo thứ tự | thứ tự và màu theo vị trí | đúng | đạt |
| 6.13 | `GET /data-sources?status=error` (run mới nhất FAILED) | chỉ nguồn lỗi | 1 nguồn `[test] FB page`, "Lỗi thu thập" | đạt |
| 6.14–6.15 | `GET /data-sources?limit=2&page=1/2` | total 3, phân trang đúng | đúng | đạt |
| 6.16 | `GET /data-sources/platform-status` (có nguồn lỗi) | facebook red "Mất kết nối", threads green | đúng; lastSync = lần SUCCESS gần nhất | đạt |
| 6.17–6.18 | `GET /data-sources/logs` có run FAILED | desc lấy error_message, lọc platform | đúng | đạt |
| 6.1 | `GET /data-sources/platform-status` | 3 nền tảng, badge theo trạng thái | facebook/threads yellow (0 nguồn), reddit green, lastSync ISO | đạt |
| 6.2 | `POST /data-sources/test-connection` | 200, kết quả từng nền tảng | facebook/threads ok; reddit ok=false (máy bị ECONNREFUSED tới reddit.com, curl cũng vậy) | đạt |
| 6.3–6.5 | `GET /data-sources` (phân trang, lọc platform/status/search, status=error) | lọc đúng | đúng; status=error rỗng vì không có run FAILED | đạt (nhánh error chưa có data) |
| 6.6–6.7 | `GET /data-sources/logs` (limit, platform) | log mới nhất trước, desc | 1 log success "r/example · 1 bài thu thập"; facebook rỗng | đạt |
| 6.8–6.10 | `PATCH /data-sources/:id/status` paused → active | đổi status, list lọc paused thấy | đúng; đã trả về active | đạt |
| 6.11–6.12 | PATCH id không có / status=error | 404 / 400 | 404 / 400 | đạt |
| 5.1–5.2 | `GET /watched-topics` thiếu / sai `x-user-id` | 401 | 401 | đạt |
| 5.3–5.4 | `POST /watched-topics` (có / không keywords) | 201, keywords mặc định [name] | đúng | đạt |
| 5.5–5.7 | POST cycle 90 / platforms rỗng / trùng | 400 | 400 | đạt |
| 5.8–5.10 | GET list, search, user khác | lọc theo user | đúng; user khác rỗng | đạt |
| 5.11–5.14 | PATCH pause, pause lần 2, list paused, resume | đổi status; lần 2 không ghi log | đúng | đạt |
| 5.15–5.16 | PATCH / DELETE của user khác | 404 | 404 | đạt |
| 5.17–5.18 | DELETE, DELETE lần 2 | 204 / 404 | 204 / 404 | đạt |
| 5.19–5.20 | `GET /watched-topics/activities`, user khác | 5 log đúng thứ tự / rỗng | đúng | đạt |

- Data test (user `jean-test`, watched topic, log, 2 topic, 5 summary, 2 source, 5 post, run, comment, metric
  đánh dấu `[test]`) đã xoá sau khi test; đếm lại các bảng khớp trạng thái trước test, source `r/example` vẫn ACTIVE.

**Curl (import Postman)** — biến `{{base_url}}` = `http://localhost:3000/api/v1`, `{{user_id}}` = id 1 user có thật

```bash
curl --location '{{base_url}}/topics/selectable'
curl --location '{{base_url}}/topics/compare?names={{topic_a}},{{topic_b}}'
curl --location '{{base_url}}/watched-topics?search=&status=active&page=1&limit=20' --header 'x-user-id: {{user_id}}'
curl --location '{{base_url}}/watched-topics' --header 'x-user-id: {{user_id}}' --header 'Content-Type: application/json' --data-raw '{"name":"AI trong giáo dục","keywords":["AI giáo dục"],"platforms":["facebook","threads"],"cycle":120}'
curl --location --request PATCH '{{base_url}}/watched-topics/{{watched_topic_id}}/status' --header 'x-user-id: {{user_id}}' --header 'Content-Type: application/json' --data-raw '{"status":"paused"}'
curl --location --request DELETE '{{base_url}}/watched-topics/{{watched_topic_id}}' --header 'x-user-id: {{user_id}}'
curl --location '{{base_url}}/watched-topics/activities?limit=10' --header 'x-user-id: {{user_id}}'
curl --location '{{base_url}}/data-sources/platform-status'
curl --location --request POST '{{base_url}}/data-sources/test-connection'
curl --location '{{base_url}}/data-sources?platform=facebook&search=&status=error&page=1&limit=20'
curl --location --request PATCH '{{base_url}}/data-sources/{{source_id}}/status' --header 'Content-Type: application/json' --data-raw '{"status":"paused"}'
curl --location '{{base_url}}/data-sources/logs?limit=20&platform=facebook'
```

## Ngoài phạm vi

- `activities` của chủ đề theo dõi theo spec là lịch sử thu thập, `lastUpdate` là lần quét gần nhất: cần
  liên kết `watched_topics` với `crawl_runs` (phối hợp người làm scrapper)
- Khi có auth (mục 1): thay `DevUserGuard` bằng guard JWT; thêm guard role ADMIN cho `data-sources`
- `/topics/selectable`, `/topics/compare` tránh `/topics/:id` nhờ thứ tự import module (có e2e chặn); nếu
  nhóm muốn có thể chuyển vào `TopicsController`

## Nhật ký

- 2026-11-05 — bước 1→3 — đọc spec, mock FE, schema; plan và quyết định được duyệt; viết app-context — làm lại: không
- 2026-11-05 — bước 4→5 — code 3 module, review 16 phát hiện, sửa theo review; đổi prefix /api/v1, công thức score — làm lại: người dùng chọn đổi code sang /api/v1 thay vì sửa spec
- 2026-11-05 — bước 6→7 — db:deploy lên Neon, gọi thật 12 endpoint + seed [test] để kiểm SQL compare/nguồn lỗi, dọn data test — làm lại: không
