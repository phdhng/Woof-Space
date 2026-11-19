# Test plan — app-noti + app-api — noti ghi nguồn bằng ref_type/ref_id (local, ghi DB staging)

**Ngày**: 2026-11-18 · **Base URL**: app-api local `http://localhost:8080`, app-noti local `http://localhost:8081` (bản build tạm đổi cổng), cả 2 ở nhánh `feat/1474-noti-reply-comment` (chưa commit) · DB: Postgres staging · Redis, RabbitMQ: container local
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (`TEACHER`); học viên 1 = `fullnameno.8@nomail.com` (chủ P1 = comment 7198); học viên 2 = `fullnameno.9@nomail.com` (có reply trong P1)
**Nguồn kỳ vọng**: mục "Plan — thu hồi noti khi xoá comment" trong `../../task-1474-comment-reply-noti.md` (phần `ref_type`/`ref_id`)
**Trạng thái**: xong

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| S | Chạy script `app-noti/script/20261118_yp_1474_notification_ref.sql` trên DB staging | sửa schema (người dùng duyệt) | bước 1 → 2 → 3 | có 2 cột, noti có `meta.comment_id` chuyển sang cột mới, index hợp lệ |
| V1 | Thu hồi thiếu `ref_type` | chỉ đọc | `POST /internal/v1/notification/revoke` có secret, `{"ref_ids":["1"]}` | 400 |
| T1 | Nhân sự reply P1 | cần seed (API) | `POST /v1/e-learning/comment` bằng `fullnameno.1`, `parent_id = 7198` | 2 noti cùng 1 lần insert, `ref_type = comment`, `ref_id` = id reply, không có `meta`; SSE học viên 1 nhận noti |
| T2 | Xoá reply T1 | cần seed (API) | `PUT /v2/comments/<id T1>` `{"status": 0}` bằng `fullnameno.1` | 2 noti `status = 0`; chưa đọc học viên 1 giảm 1, SSE đẩy số mới; câu thu hồi dùng `idx_notification_ref` |

## 2. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-18 09:23 UTC | S bước 1: thêm cột | `public.notification` | — | — | có `ref_type`, `ref_id` |
| 2026-11-18 09:23 UTC | S bước 2: backfill | `public.notification` | 41301, 41302, 41303 | `meta = {"comment_id": 7225 / 7225 / 7227}` | `ref_type = comment`, `ref_id = 7225 / 7225 / 7227`, `meta = {}` |
| 2026-11-18 09:23 UTC | S bước 3: index | `public.notification` | `idx_notification_ref` | — | tạo mới, hợp lệ |
| 2026-11-18 09:44 UTC | T1: `fullnameno.1` reply P1 | `public.comment_v2` | 7228 | — | tạo mới |
| 2026-11-18 09:44 UTC | side effect T1 (app-noti) | `public.notification` | 41448, 41449 | — | tạo mới |
| 2026-11-18 09:45 UTC | T2: xoá reply 7228 | `public.comment_v2` | 7228 | `status = 1` | `status = 0` |
| 2026-11-18 09:45 UTC | side effect T2 (app-noti) | `public.notification` | 41448, 41449 | `status = 1` | `status = 0` |

## 3. Kết quả

| Case | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|
| S | cột, backfill, index | `COMMIT`; `UPDATE 3`; `idx_notification_ref` `indisvalid = true` | đạt |
| V1 | 400 | 400, `payload_invalid ... RefType ... required` | đạt |
| T1 | 2 noti có ref, 1 lần insert | reply 7228; noti 41448 (`fullnameno.8`), 41449 (`fullnameno.9`), cùng `created_at`, `ref_type = comment`, `ref_id = 7228`, `meta = null`; chưa đọc học viên 1: 604 → 605; SSE nhận noti 41448 | đạt |
| T2 | thu hồi theo ref, dùng index | 7228, 41448, 41449 `status = 0`; chưa đọc học viên 1: 605 → 604; SSE `{"unread_count":604}`; EXPLAIN: `Index Scan using idx_notification_ref`, 0.17 ms | đạt |

Luồng push (`batchInsertAndPublish`) không chạy thật; model `Notification` có thêm 2 cột, cột đã có trên DB staging.

## 4. Dọn data

Chưa chạy — comment 7228 và noti 41448, 41449 (đã `status = 0`) được giữ lại. Để xoá: chạy `rollback.sql` cùng thư mục. Cột và index mới giữ lại (là thay đổi schema thật; rollback ở cuối file script SQL).
