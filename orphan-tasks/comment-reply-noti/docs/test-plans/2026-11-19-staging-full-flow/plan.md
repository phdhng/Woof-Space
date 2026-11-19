# Test plan — staging — full luồng noti trả lời comment và thu hồi khi xoá

**Ngày**: 2026-11-19 · **Base URL**: app-api `STAGING_APP_API_BASE_URL` (staging `3bed02228`), app-noti `https://api-notification-stg.youpass.vn` (staging `4217533`)
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (`TEACHER`); học viên 1 = `fullnameno.8@nomail.com` (`END_USER`, chủ P1 = comment 7198); học viên 2 = `fullnameno.9@nomail.com` (`END_USER`, có reply trong P1)
**Nguồn kỳ vọng**: mô tả task YP-1474 (mục "Hướng giải quyết", "Bổ sung 16/11") và checklist của task
**Trạng thái**: xong (lần 5, sau khi app-noti staging chạy bản mới)

Nội dung comment có tiền tố `[test]`. SSE mở bằng token học viên 1 tới `GET /v1/notifications/stream` của app-noti staging.

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| B | Chạy lại bước 2 (backfill) của script SQL | sửa data (DB staging) | `UPDATE ... WHERE meta ? 'comment_id' AND ref_type IS NULL` | chuyển noti tạo trong lúc deploy (nếu có); hiện đếm được 0 dòng cần chuyển |
| F1 | Nhân sự trả lời P1 | cần seed (API) | `POST /v1/e-learning/comment` bằng `fullnameno.1`, `parent_id = 7198` | 2 noti mới: học viên 1 title "Bình luận của bạn vừa được phản hồi đó!", học viên 2 title "Bình luận mà bạn đang theo dõi vừa được phản hồi"; chip "Giáo viên"; `ref_type = comment`, `ref_id` = id reply; cùng `url` có `child_comment_id`, `action = VIEW_CMT_REPLY`; nhân sự không nhận; SSE học viên 1 nhận noti |
| F2 | Học viên 2 trả lời P1 | cần seed (API) | `POST /v1/e-learning/comment` bằng `fullnameno.9`, `parent_id = 7198` | không có noti mới cho ai |
| F3 | Nhân sự xoá reply F1 | cần seed (API) | `PUT /v2/comments/<id F1>` `{"status": 0}` bằng `fullnameno.1` | 2 noti F1 `status = 0`; chưa đọc học viên 1 giảm 1; SSE nhận `unread_count` mới; `GET /v1/notifications` của học viên 1 không còn noti F1 |
| F4 | Học viên 1 tạo P2, nhân sự trả lời P2, học viên 1 xoá P2 | cần seed (API) | tạo P2, reply, `PUT /v2/comments/<P2>` `{"status": 0}` bằng `fullnameno.8` | noti của reply trong P2 `status = 0` |
| F5 | Xoá lại P2 | cần seed (API) | `PUT /v2/comments/<P2>` lần nữa | 200, không noti nào đổi |
| F6 | Gọi route thu hồi không có secret | chỉ đọc | `POST /internal/v1/notification/revoke` | 401 |

## 2. Data

**Data cần tạo** (cần duyệt)
| Case | Cách tạo | Endpoint | Tạo gì |
|---|---|---|---|
| F1 | gọi API | `POST /v1/e-learning/comment` | 1 reply + 2 dòng `public.notification` |
| F2 | gọi API | `POST /v1/e-learning/comment` | 1 reply |
| F3 | gọi API | `PUT /v2/comments/:id` | reply F1 và 2 noti → `status = 0` |
| F4 | gọi API | `POST /v1/e-learning/comment`, `PUT /v2/comments/:id` | 1 comment cha + 1 reply + 1 noti, tất cả → `status = 0` |

Tổng: 4 dòng `public.comment_v2`, 3 dòng `public.notification`. File rollback: `rollback.sql` cùng thư mục (điền id sau khi chạy).

## 3. Các bước

1. Login 3 tài khoản qua app-api staging (không đổi data)
2. Chạy B, F6
3. Mở SSE học viên 1 chạy nền, chạy F1 → F5; sau mỗi bước `SELECT` bảng `notification`, `comment_v2`
4. Đóng SSE, xoá file tạm

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-19 07:47 UTC | B: chạy lại backfill | `public.notification` | — | — | `UPDATE 0` |
| 2026-11-19 07:47 UTC | F1: `fullnameno.1` reply P1 | `public.comment_v2` | 7229 | — | tạo mới |
| 2026-11-19 07:47 UTC | side effect F1 (app-noti) | `public.notification` | 41450, 41451 | — | tạo mới |
| 2026-11-19 07:57 UTC | B lần 2: chạy lại backfill | `public.notification` | 41450, 41451 | `meta = {"comment_id": 7229}` | `ref_type = comment`, `ref_id = 7229`, `meta = {}` |
| 2026-11-19 07:57 UTC | F1 lần 2: `fullnameno.1` reply P1 | `public.comment_v2` | 7230 | — | tạo mới |
| 2026-11-19 07:57 UTC | side effect F1 lần 2 (app-noti) | `public.notification` | 41452, 41453 | — | tạo mới, không có `ref`, không có `meta` |
| 2026-11-19 07:58 UTC | điền tay ref cho noti test | `public.notification` | 41452, 41453 | `ref_type`, `ref_id` rỗng | `ref_type = comment`, `ref_id = 7230` |
| 2026-11-19 08:04 UTC | F1 lần 3: `fullnameno.1` reply P1 | `public.comment_v2` | 7231 | — | tạo mới |
| 2026-11-19 08:04 UTC | side effect F1 lần 3 (app-noti) | `public.notification` | 41454, 41455 | — | tạo mới, không có `ref` |
| 2026-11-19 08:05 UTC | điền tay ref cho noti test | `public.notification` | 41454, 41455 | `ref_type`, `ref_id` rỗng | `ref_type = comment`, `ref_id = 7231` |
| 2026-11-19 08:08 UTC | F1 lần 4: `fullnameno.1` reply P1 | `public.comment_v2` | 7232 | — | tạo mới |
| 2026-11-19 08:08 UTC | side effect F1 lần 4 (app-noti) | `public.notification` | 41456, 41457 | — | tạo mới, không có `ref` |
| 2026-11-19 08:09 UTC | điền tay ref cho noti test | `public.notification` | 41456, 41457 | `ref_type`, `ref_id` rỗng | `ref_type = comment`, `ref_id = 7232` |
| 2026-11-19 08:10 UTC | F1 lần 5: `fullnameno.1` reply P1 | `public.comment_v2` | 7233 | — | tạo mới |
| 2026-11-19 08:10 UTC | side effect F1 (app-noti) | `public.notification` | 41458, 41459 | — | tạo mới |
| 2026-11-19 08:10 UTC | F2: `fullnameno.9` reply P1 | `public.comment_v2` | 7234 | — | tạo mới |
| 2026-11-19 08:11 UTC | F3: xoá reply 7233 | `public.comment_v2`, `public.notification` | 7233; 41458, 41459 | `status = 1` | `status = 0` |
| 2026-11-19 08:11 UTC | F4: `fullnameno.8` tạo P2, `fullnameno.1` reply | `public.comment_v2` | 7235, 7236 | — | tạo mới |
| 2026-11-19 08:11 UTC | side effect F4 (app-noti) | `public.notification` | 41460 | — | tạo mới |
| 2026-11-19 08:11 UTC | F4: `fullnameno.8` xoá P2 | `public.comment_v2`, `public.notification` | 7235, 7236; 41460 | `status = 1` | `status = 0` |

## 5. Kết quả

| Case | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|
| B | 0 dòng cần chuyển | `UPDATE 0` | đạt |
| F6 | 401 | 401 | đạt |
| F1 | 2 noti đúng nội dung, có `ref_type`/`ref_id` | reply 7229; noti 41450 (`fullnameno.8`, "Bình luận của bạn vừa được phản hồi đó!"), 41451 (`fullnameno.9`, "Bình luận mà bạn đang theo dõi vừa được phản hồi"), chip "Giáo viên", `url` có `child_comment_id=7229&comment_id=7198`, `action = VIEW_CMT_REPLY`; chưa đọc học viên 1: 604 → 605; SSE nhận noti 41450. Nhưng `ref_type`/`ref_id` rỗng, `meta = {"comment_id": 7229}` và 2 noti insert cách nhau 0.17 giây | không đạt — staging đang chạy bản cũ |

| F1 lần 2 (sau khi build lại) | như trên | reply 7230; noti 41452 (`fullnameno.8`), 41453 (`fullnameno.9`) đúng tiêu đề, chip, `action`; chưa đọc học viên 1: 605 → 606; SSE nhận noti 41452. `meta = null` (app-api đã chạy bản mới) nhưng `ref_type`/`ref_id` rỗng và 2 noti insert cách nhau 0.14 giây (app-noti vẫn bản cũ, bỏ qua 2 trường ref) | không đạt — app-noti staging chưa chạy bản mới |

| F1 lần 3 (người dùng báo app-noti build xong) | như trên | reply 7231; noti 41454, 41455 đúng nội dung, chưa đọc 606 → 607, SSE nhận noti; `ref` vẫn rỗng, 2 noti insert cách nhau 0.22 giây | không đạt — app-noti staging vẫn bản cũ |
| F1 lần 4 (sau khi người dùng pull tay code app-noti staging) | như trên | reply 7232; noti 41456, 41457 đúng nội dung, chưa đọc 607 → 608; `ref` vẫn rỗng, insert cách nhau 0.15 giây | không đạt — app-noti staging vẫn bản cũ |
| F1 lần 5 | 2 noti đúng nội dung, có ref | reply 7233; noti 41458 (`fullnameno.8`), 41459 (`fullnameno.9`) đúng tiêu đề, chip "Giáo viên", `action = VIEW_CMT_REPLY`, `ref_type = comment`, `ref_id = 7233`, `meta = null`, cùng `created_at`; giáo viên không nhận; chưa đọc học viên 1: 608 → 609; SSE nhận noti 41458 | đạt |
| F2 | không noti | reply 7234 của `fullnameno.9`; 0 noti mới | đạt |
| F3 | thu hồi 2 noti, SSE số mới | 200; 41458, 41459 `status = 0`; chưa đọc học viên 1: 609 → 608; SSE `{"unread_count":608}`; `GET /v1/notifications` không còn 41458, `unread_count = 608` | đạt |
| F4 | thu hồi noti của reply trong P2 | P2 7235, reply 7236, noti 41460 (`ref_id = 7236`); học viên 1 xoá P2 → 200; 7235, 7236, 41460 `status = 0` | đạt |
| F5 | 200, không noti nào đổi | 200; `updated_at` của 41460 không đổi | đạt |

Sau F5 không còn noti trả lời comment nào thiếu cả `ref` lẫn `meta`.

Lần 2: app-api staging đã có `3bed02228`; app-noti staging `4217533` CircleCI vẫn `failure`. 2 noti 41452, 41453 được điền tay `ref` để vẫn thu hồi được sau này; không còn noti trả lời comment nào khác thiếu cả `ref` lẫn `meta`. Dừng trước F2–F5.

Lần 1: Staging chưa chạy commit merge mới: app-api vẫn gửi `meta.comment_id` (bản 0b71ace56), app-noti vẫn insert từng noti. CircleCI `build-dockerimage-staging` của app-noti `4217533` báo `failure`; app-api `3bed02228` trạng thái `pending`.

## 6. Dọn data

Chưa chạy — comment 7229–7236 và noti 41450–41460 (đang hiện) giữ lại. Để xoá: chạy `rollback.sql` cùng thư mục.
