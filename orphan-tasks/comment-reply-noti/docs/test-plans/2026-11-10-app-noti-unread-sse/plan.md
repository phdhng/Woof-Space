# Test plan — app-noti — home_listing_only xoá cache số chưa đọc và đẩy SSE (local, ghi DB staging)

**Ngày**: 2026-11-10 · **Base URL**: app-noti local `http://localhost:8080`, nhánh `feat/1474-noti-reply-comment` (chưa commit) · DB: Postgres staging · Redis, RabbitMQ: container local (`redis-db`, `app-api-rabbitmq-1`)
**Tài khoản test**: học viên = `fullnameno.8@nomail.com` (`END_USER`), lấy token bằng login app-api staging
**Nguồn kỳ vọng**: yêu cầu ngày 2026-11-10 "số trên chấm đỏ không tăng khi có noti reply", mục "Plan — số noti chưa đọc" trong `../../task-1474-comment-reply-noti.md`
**Trạng thái**: chờ duyệt

app-api local cũng chạy cổng 8080 nên không chạy cùng lúc; test gọi thẳng `POST /internal/v1/notification` của app-noti với đúng body app-api gửi khi nhân sự reply (`action = home_listing_only`). SSE và cache dùng Redis local, nên không ảnh hưởng Redis staging.

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| 1 | Kết nối SSE khi cache cũ | chỉ đọc (Redis local) | đặt `sse:unread_count:<học viên>` = 999 ở Redis local; mở `GET /v1/notifications/stream` bằng token học viên | nhận `event: unread_count` với `unread_count = 999` (số lấy từ cache cũ) |
| 2 | Tạo noti `home_listing_only` khi SSE đang mở | cần seed (API) | giữ kết nối case 1; `POST /internal/v1/notification` với header `X-Internal-Secret`, `action = home_listing_only`, 1 target `user_id` = học viên, `title` có tiền tố `[test]` | 200; luồng SSE nhận `event: notification` với `id` của noti mới; key `sse:unread_count:<học viên>` trên Redis local bị xoá |
| 3 | Kết nối lại SSE | chỉ đọc | đóng và mở lại `GET /v1/notifications/stream` | nhận `unread_count` = số noti chưa đọc đếm từ DB (`SELECT count(*)` cùng điều kiện), key cache được tạo lại |

Luồng push (`batchInsertAndPublish`) chỉ được tách hàm, hành vi không đổi; không chạy thật vì cần template và CSV/Metabase — kiểm bằng review code.

## 2. Data

**Data cần tạo** (cần duyệt)
| Case | Cách tạo | Endpoint | Tạo gì |
|---|---|---|---|
| 2 | gọi API | `POST /internal/v1/notification` | 1 dòng `public.notification` cho học viên `fullnameno.8` |

Tổng: 1 dòng `public.notification`. File rollback: `rollback.sql` cùng thư mục (điền id sau khi tạo).

## 3. Các bước

1. Chạy app-noti local `rest-service` (env: DB staging từ `test-env/.env.dbstaging`; Redis, RabbitMQ local; `jwt_secret` và secret nội bộ giống app-api local)
2. Login học viên qua app-api staging lấy token (không đổi data)
3. Case 1: đặt cache 999 ở Redis local, mở SSE bằng curl chạy nền, ghi output ra file tạm
4. Case 2: gọi API, ghi id vào change log; kiểm output SSE và `EXISTS` key trên Redis local
5. Case 3: mở lại SSE, so `unread_count` với `SELECT count(*)`
6. Dừng app-noti local, xoá file tạm

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|

## 5. Kết quả

| Case | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|

## 6. Dọn data

Chưa chạy.
