# Test plan — app-api staging — nhân sự role TEACHER trả lời comment có gửi noti không

**Ngày**: 2026-11-12 · **Base URL**: `STAGING_APP_API_BASE_URL` (bản đã merge `1e09fb31f`) · app-noti: staging
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (`TEACHER`); học viên 1 = `fullnameno.8@nomail.com` (`END_USER`, chủ P1 = comment 7198); học viên 2 = `fullnameno.9@nomail.com` (`END_USER`, có reply 7207, 7216 trong P1)
**Nguồn kỳ vọng**: QC báo nhân sự role TEACHER trả lời comment thì học viên không nhận noti (comment 7222 của `quyenltv191@gmail.com` vào 7209 lúc 08:47 UTC không sinh noti, trong khi reply của OPS 7221 lúc 08:41 sinh noti 41101, 41102)
**Trạng thái**: xong

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| T1 | TEACHER trả lời P1 trên staging | cần seed (API) | `fullnameno.1` reply P1 | 200; 2 noti mới: học viên 1 title "Bình luận của bạn vừa được phản hồi đó!", học viên 2 title "Bình luận mà bạn đang theo dõi vừa được phản hồi"; chip "Giáo viên"; giáo viên không nhận noti |

## 2. Data

**Data cần tạo** (cần duyệt)
| Case | Cách tạo | Endpoint | Tạo gì |
|---|---|---|---|
| T1 | gọi API | `POST /v1/e-learning/comment` (form-data, `section = writing_ai_task_1`, nội dung tiền tố `[test]`) | 1 dòng `public.comment_v2` + 2 dòng `public.notification` (side effect app-noti) |

File rollback: `rollback.sql` cùng thư mục (điền id sau khi chạy).

## 3. Các bước

1. Login `fullnameno.1` qua staging (không đổi data)
2. Gọi T1, ghi id vào change log
3. Đợi vài giây, `SELECT` bảng `public.notification` của 3 tài khoản từ thời điểm gọi

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-12 09:59 UTC | T1: nhân sự `fullnameno.1` reply P1 | `public.comment_v2` | 7223 | — | tạo mới |
| 2026-11-12 09:59 UTC | side effect T1 (app-noti), học viên 1 | `public.notification` | 41151 | — | tạo mới |
| 2026-11-12 09:59 UTC | side effect T1 (app-noti), học viên 2 | `public.notification` | 41152 | — | tạo mới |

## 5. Kết quả

| Case | Request | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|---|
| T1 | `fullnameno.1` reply P1 | 2 noti, chip "Giáo viên" | 200, reply 7223; noti 41151 cho `fullnameno.8` title "Bình luận của bạn vừa được phản hồi đó!", noti 41152 cho `fullnameno.9` title "Bình luận mà bạn đang theo dõi vừa được phản hồi"; cả 2 chip "Giáo viên", url `…&child_comment_id=7223&comment_id=7198`; giáo viên không nhận noti | đạt |

Case QC báo (reply 7222 của `quyenltv191@gmail.com`): tài khoản hiện là `TEACHER`, nhưng `last_page` trên Directus là trang role `END_USER` (`/users/roles/49b19b3a…`) với `last_access` 08:44:11 UTC, 3 phút trước khi reply (08:47:07 UTC). app-api lấy role người trả lời từ claim `role` trong JWT; token trên web được cấp trước khi đổi role nên vẫn mang role `END_USER`, hàm gửi noti bỏ qua như học viên trả lời. QC cần đăng xuất, đăng nhập lại rồi thử lại.

## 6. Dọn data

Chưa chạy — comment 7223 và noti 41151, 41152 được giữ lại trên staging. Để xoá: chạy `rollback.sql` cùng thư mục bằng psql với biến trong `test-env/.env.dbstaging`.
