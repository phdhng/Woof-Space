# Test plan — app-api — noti cho học viên đang theo dõi comment khi nhân sự trả lời (local, ghi DB staging)

**Ngày**: 2026-11-12 · **Base URL**: app-api local `http://localhost:8080`, nhánh `feat/1474-noti-reply-comment` (chưa commit) · app-noti: staging
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (`TEACHER`); học viên 1 = `fullnameno.8@nomail.com` (`END_USER`, chủ P1 = comment 7198); học viên 2 = `fullnameno.9@nomail.com` (`END_USER`, đã có reply 7207 trong P1)
**Nguồn kỳ vọng**: yêu cầu bổ sung của người dùng ngày 2026-11-12 — nhân sự trả lời comment cha thì các học viên khác có comment con trong thread đó cũng nhận noti, title "Bình luận mà bạn đang theo dõi vừa được phản hồi"
**Trạng thái**: xong

Dùng lại comment gốc P1 (7198). Thread hiện có reply của giáo viên `fullnameno.1` (7200, 7201, 7204, 7206, 7211, 7212), học viên 2 (7207), học viên 1 (7208). Chung: `POST /v1/e-learning/comment` (form-data), `section = writing_ai_task_1`, nội dung có tiền tố `[test]`.

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| A | Nhân sự trả lời P1 có học viên khác trong thread | cần seed (API) | nhân sự reply P1 | 200; đúng 2 noti mới: học viên 1 nhận title/mô tả cũ ("…bình luận của bạn…"), học viên 2 nhận title "Bình luận mà bạn đang theo dõi vừa được phản hồi" và mô tả "…bình luận mà bạn đang theo dõi…"; cùng `url`, `action = VIEW_CMT_REPLY`; giáo viên không nhận noti; log `comment.reply_noti.sent` có `follower_count = 1` |
| C | Học viên trả lời trong thread | cần seed (API) | học viên 2 reply P1 | 200; không có noti mới cho ai |

## 2. Data

**Data cần tạo** (cần duyệt)
| Case | Cách tạo | Endpoint | Tạo gì |
|---|---|---|---|
| A | gọi API | `POST /v1/e-learning/comment` | 1 reply của nhân sự vào P1 + 2 dòng `public.notification` (side effect app-noti) |
| C | gọi API | `POST /v1/e-learning/comment` | 1 reply của học viên 2 vào P1 |

Tổng: 2 dòng `public.comment_v2`, 2 dòng `public.notification`. File rollback: `rollback.sql` cùng thư mục (điền id sau khi chạy).

## 3. Các bước

1. Chạy app-api local (code đang sửa), login 2 tài khoản nhân sự và học viên 2 (không đổi data)
2. Gọi A → C, ghi id vào change log
3. Kiểm `SELECT` bảng `public.notification` của học viên 1, học viên 2, giáo viên từ thời điểm bắt đầu
4. Dừng app-api local

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-12 05:53 UTC | case A: nhân sự `fullnameno.1` reply P1 | `public.comment_v2` | 7215 | — | tạo mới |
| 2026-11-12 05:53 UTC | side effect case A (app-noti), học viên 1 | `public.notification` | 41096 | — | tạo mới |
| 2026-11-12 05:53 UTC | side effect case A (app-noti), học viên 2 | `public.notification` | 41097 | — | tạo mới |
| 2026-11-12 05:53 UTC | case C: học viên 2 `fullnameno.9` reply P1 | `public.comment_v2` | 7216 | — | tạo mới |

## 5. Kết quả

| Case | Request | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|---|
| A | nhân sự reply P1 | 2 noti: chủ P1 nội dung cũ, học viên 2 nội dung "đang theo dõi"; giáo viên không nhận | 200, reply 7215; noti 41096 cho `fullnameno.8` title "Bình luận của bạn vừa được phản hồi đó!", mô tả "…vừa phản hồi bình luận của bạn: [test]…"; noti 41097 cho `fullnameno.9` title "Bình luận mà bạn đang theo dõi vừa được phản hồi", mô tả "…vừa phản hồi bình luận mà bạn đang theo dõi: [test]…"; cả 2 cùng `url` trang writing + `child_comment_id=7215&comment_id=7198`, `action = VIEW_CMT_REPLY`; `fullnameno.1` không có noti mới | đạt |
| C | học viên 2 reply P1 | không có noti | 200, reply 7216; không có noti mới cho cả 3 tài khoản | đạt |

Không đối chiếu được log `comment.reply_noti.sent` (`follower_count`): log zap của app-api local không ghi ra stdout đã chuyển hướng.

## 6. Dọn data

Chưa chạy — 2 comment (7215, 7216) và 2 noti (41096, 41097) được giữ lại trên staging. Để xoá: chạy `rollback.sql` cùng thư mục bằng psql với biến trong `test-env/.env.dbstaging`.
