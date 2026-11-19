# Test plan — app-noti + app-api — thu hồi noti khi xoá comment (local, ghi DB staging)

**Ngày**: 2026-11-16 · **Base URL**: app-api local `http://localhost:8080`, app-noti local `http://localhost:8081`, cả 2 ở nhánh `feat/1474-noti-reply-comment` (chưa commit) · DB: Postgres staging · Redis, RabbitMQ: container local
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (`TEACHER`); học viên 1 = `fullnameno.8@nomail.com` (`END_USER`, chủ P1 = comment 7198); học viên 2 = `fullnameno.9@nomail.com` (`END_USER`, có reply trong P1); token login app-api staging
**Nguồn kỳ vọng**: mục "Plan — thu hồi noti khi xoá comment" trong `../../task-1474-comment-reply-noti.md`
**Trạng thái**: xong

app-noti và app-api đều cố định cổng 8080 trong code, nên app-noti chạy từ bản build tạm trong scratchpad đã đổi cổng sang 8081 (không sửa repo). app-api đặt `NOTIFICATION_SERVICE__HOST=http://localhost:8081`, cùng `INTERNAL_SERVICE_SECRET` với app-noti. SSE và cache dùng Redis local, không đụng Redis staging.

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| R1 | Nhân sự reply P1 | cần seed (API) | `POST /v1/e-learning/comment` bằng `fullnameno.1`, `parent_id = 7198` | 200; 2 noti mới cho học viên 1 và 2, `meta = {"comment_id": <id reply>}` |
| R2 | Xoá reply vừa tạo | cần seed (API) | `PUT /v2/comments/<id R1>` body `{"status": 0}` bằng `fullnameno.1`; trước đó mở SSE của học viên 1 | 200; 2 noti ở R1 thành `status = 0`; SSE học viên 1 nhận `event: unread_count` bằng số đếm từ DB, giảm 1 so với trước khi xoá (noti chưa xem); `GET /v1/notifications` của học viên 1 không còn noti đó |
| R3 | Nhân sự reply P2 rồi học viên 1 xoá comment cha P2 | cần seed (API) | tạo P2 bằng học viên 1, nhân sự reply P2, rồi học viên 1 `PUT /v2/comments/<P2>` `{"status": 0}` | noti của reply trong P2 thành `status = 0` (thu hồi qua comment con) |
| R4 | Xoá comment không có noti | cần seed (API) | `PUT /v2/comments/<P2>` lần nữa (đã inactive) | 200; không noti nào đổi |
| R5 | Gọi route revoke không có secret | chỉ đọc | `POST /internal/v1/notification/revoke` không header `X-Internal-Secret` | 401 |
| R6 | Body rỗng | chỉ đọc | `POST /internal/v1/notification/revoke` có secret, `{"comment_ids": []}` | 400 |

## 2. Data

**Data cần tạo** (cần duyệt)
| Case | Cách tạo | Endpoint | Tạo gì |
|---|---|---|---|
| R1 | gọi API | `POST /v1/e-learning/comment` | 1 reply vào P1 + 2 dòng `public.notification` |
| R2 | gọi API | `PUT /v2/comments/:id` | sửa `status` reply R1 → 0, 2 noti R1 → `status = 0` |
| R3 | gọi API | `POST /v1/e-learning/comment`, `PUT /v2/comments/:id` | 1 comment cha P2 (học viên 1) + 1 reply (nhân sự) + 1 noti; P2 và reply → `status = 0`, noti → `status = 0` |

Tổng: 3 dòng `public.comment_v2`, 3 dòng `public.notification`, đều kết thúc ở `status = 0`. File rollback: `rollback.sql` cùng thư mục (điền id sau khi chạy).

## 3. Các bước

1. Người dùng mở Docker; chạy container Redis và RabbitMQ local
2. Build app-noti tạm (cổng 8081) trong scratchpad, chạy `rest-service` (DB staging, Redis/RabbitMQ local)
3. Chạy app-api local (DB staging, `NOTIFICATION_SERVICE__HOST` trỏ app-noti local)
4. Login 3 tài khoản qua app-api staging (không đổi data)
5. Chạy R5, R6 → R1 → R2 (SSE học viên 1 chạy nền) → R3 → R4; sau mỗi bước `SELECT` bảng `notification`, `comment_v2`
6. Dừng 2 service, xoá file tạm

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-16 08:21 UTC | R1: `fullnameno.1` reply P1 | `public.comment_v2` | 7225 | — | tạo mới |
| 2026-11-16 08:21 UTC | side effect R1 (app-noti) | `public.notification` | 41301, 41302 | — | tạo mới |
| 2026-11-16 08:21 UTC | R2: `fullnameno.1` xoá reply 7225 | `public.comment_v2` | 7225 | `status = 1` | `status = 0` |
| 2026-11-16 08:21 UTC | side effect R2 (app-noti) | `public.notification` | 41301, 41302 | `status = 1` | `status = 0` |
| 2026-11-16 08:22 UTC | R3: `fullnameno.8` tạo P2, `fullnameno.1` reply | `public.comment_v2` | 7226, 7227 | — | tạo mới |
| 2026-11-16 08:22 UTC | side effect R3 (app-noti) | `public.notification` | 41303 | — | tạo mới |
| 2026-11-16 08:22 UTC | R3: `fullnameno.8` xoá P2 | `public.comment_v2` | 7226, 7227 | `status = 1` | `status = 0` |
| 2026-11-16 08:22 UTC | side effect R3 (app-noti) | `public.notification` | 41303 | `status = 1` | `status = 0` |

## 5. Kết quả

| Case | Request | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|---|
| R5 | revoke không secret | 401 | 401 | đạt |
| R6 | revoke `comment_ids: []` | 400 | 400, `error_code = bad_request` (lỗi bind bọc 2 `%w` không tra ra `payload_invalid`, cùng cách xử lý các handler có sẵn) | đạt |
| R1 | nhân sự reply P1 | 2 noti có `meta.comment_id` | reply 7225; noti 41301 (`fullnameno.8`), 41302 (`fullnameno.9`), `meta = {"comment_id": 7225}`; chưa đọc của học viên 1: 592 → 593 | đạt |
| R2 | nhân sự xoá reply 7225 | 2 noti `status = 0`, SSE đẩy số mới, danh sách không còn noti | 200; 7225 `status = 0`; 41301, 41302 `status = 0`; chưa đọc học viên 1: 593 → 592; SSE học viên 1 nhận `event: unread_count` `{"unread_count":592}`; `GET /v1/notifications` không còn 41301, `unread_count = 592` | đạt |
| R3 | học viên 1 xoá comment cha P2 (7226) có reply 7227 của nhân sự | noti của reply bị thu hồi | 200; 7226, 7227 `status = 0`; noti 41303 (`comment_id = 7227`) `status = 0` | đạt |
| R4 | xoá lại 7226 | 200, không noti nào đổi | 200; app-noti nhận revoke trả 200, không noti nào đổi `status` | đạt |

app-noti chạy bản build tạm cổng 8081 (DB staging, Redis/RabbitMQ container local), app-api local cổng 8080 trỏ app-noti local.

## 6. Dọn data

Chưa chạy — comment 7225, 7226, 7227 và noti 41301, 41302, 41303 (đều đã `status = 0`) được giữ lại trên staging. Để xoá: chạy `rollback.sql` cùng thư mục bằng psql với biến trong `test-env/.env.dbstaging`.
