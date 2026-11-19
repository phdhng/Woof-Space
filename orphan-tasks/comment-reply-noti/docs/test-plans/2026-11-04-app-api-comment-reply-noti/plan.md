# Test plan — app-api — noti khi nhân sự trả lời comment, bổ sung (local, ghi DB staging)

**Ngày**: 2026-11-04 · **Base URL**: app-api local `http://localhost:8080`, nhánh `feat/1474-noti-reply-comment` @ `371747b1d` · app-noti: staging
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (`TEACHER`); học viên 1 = `fullnameno.8@nomail.com` (`END_USER`, chủ P1 = comment 7198); học viên 2 = `fullnameno.9@nomail.com` (`END_USER`)
**Nguồn kỳ vọng**: checklist của task YP-1474 + plan trong `../../task-1474-comment-reply-noti.md`
**Trạng thái**: xong

Bổ sung cho lần chạy `../2026-11-03-app-api-comment-reply-noti/plan.md`, dùng lại comment gốc P1 (7198) của học viên 1. Chung: `POST /v1/e-learning/comment` (form-data), `section = writing_ai_task_1`, nội dung có tiền tố `[test]`.

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| A | Test lại sau khi sửa code (bỏ đăng ký ở `ai.go`, `TruncateRunes` chuyển sang `pkg/utils`) | cần seed (API) | nhân sự reply P1, nội dung HTML dài có dấu, `reference_url` trang reading | 200; đúng 1 noti mới cho học viên 1, nội dung cắt 100 rune + "...", link về trang của P1 |
| C1 | Học viên trả lời comment của học viên khác (checklist 2) | cần seed (API) | học viên 2 reply P1 | 200; không có noti mới cho học viên 1 |
| C2 | Học viên tự trả lời comment của mình (checklist 2) | cần seed (API) | học viên 1 reply P1 | 200; không có noti mới |
| B | Noti có trong danh sách của học viên (checklist 1) | chỉ đọc | `GET /v1/notifications` bằng token học viên 1 | noti của case A và 40639, 40640 nằm trong `items`; `extra.unread_count` bằng số noti chưa đọc đếm từ DB |

## 2. Data

**Data cần tạo** (đã duyệt)
| Case | Cách tạo | Endpoint | Tạo gì |
|---|---|---|---|
| A | gọi API | `POST /v1/e-learning/comment` | 1 reply của nhân sự vào P1 + 1 dòng `public.notification` (side effect app-noti) |
| C1 | gọi API | `POST /v1/e-learning/comment` | 1 reply của học viên 2 vào P1 |
| C2 | gọi API | `POST /v1/e-learning/comment` | 1 reply của học viên 1 vào P1 |

Tổng: 3 dòng `public.comment_v2`, 1 dòng `public.notification`. File rollback: `rollback.sql` cùng thư mục.

## 3. Các bước

1. Chạy app-api local (commit `371747b1d`), login 3 tài khoản (không đổi data)
2. Gọi A → C1 → C2, ghi id vào change log
3. Kiểm `SELECT` bảng `public.notification` của học viên 1 từ thời điểm bắt đầu
4. Gọi B, đối chiếu với `SELECT count(*)` noti chưa đọc của học viên 1
5. Dừng app-api local

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-04 09:01 UTC | case A: nhân sự `fullnameno.1` reply P1 | `public.comment_v2` | 7206 | — | tạo mới |
| 2026-11-04 09:01 UTC | side effect case A (app-noti) | `public.notification` | 40689 | — | tạo mới |
| 2026-11-04 09:02 UTC | case C1: học viên 2 `fullnameno.9` reply P1 | `public.comment_v2` | 7207 | — | tạo mới |
| 2026-11-04 09:03 UTC | case C2: học viên 1 `fullnameno.8` tự reply P1 | `public.comment_v2` | 7208 | — | tạo mới |

## 5. Kết quả

| Case | Request | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|---|
| A | nhân sự reply P1 từ trang reading, nội dung HTML dài có dấu | 1 noti mới, cắt 100 rune, link trang P1 | 200, reply 7206; noti 40689 duy nhất kể từ lúc bắt đầu, nội dung 100 rune + "...", không còn HTML, `url` = trang writing của P1 + `child_comment_id=7206&comment_id=7198`, `action = MORE` | đạt |
| C1 | học viên 2 reply comment của học viên 1 | không có noti | 200, reply 7207, không có noti mới | đạt |
| C2 | học viên 1 tự reply comment của mình | không có noti | 200, reply 7208, không có noti mới | đạt |
| B | `GET /v1/notifications?page=1&page_size=20` bằng token học viên 1 | 40689, 40640, 40639 trong `items`; `unread_count` khớp DB | 200; cả 3 noti có trong trang 1, 40689 đứng đầu; `extra.unread_count = 542`, khớp `SELECT count(*)` noti chưa đọc của học viên 1 | đạt |

## 6. Dọn data

Chưa chạy — 3 comment (7206–7208) và 1 noti (40689) được giữ lại trên staging. Để xoá: chạy `rollback.sql` cùng thư mục bằng psql với biến trong `test-env/.env.dbstaging`.
