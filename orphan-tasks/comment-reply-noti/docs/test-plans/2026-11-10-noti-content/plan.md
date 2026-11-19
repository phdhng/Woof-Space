# Test plan — app-api + homepage — nội dung noti reply comment (local, ghi DB staging)

**Ngày**: 2026-11-10 · **BE**: app-api local `http://localhost:8080`, nhánh `feat/1474-noti-reply-comment` (chưa commit) trỏ DB staging, app-noti staging · **FE**: homepage local nhánh `feat/1474-noti-reply-comment` (chưa commit), chạy với biến môi trường `NEXT_PUBLIC_API` = base URL app-api staging (không sửa file `.env`, file này trỏ production)
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (`TEACHER`); học viên = `fullnameno.8@nomail.com` (`END_USER`, chủ comment gốc P1 = 7198)
**Nguồn kỳ vọng**: yêu cầu chỉnh nội dung ngày 2026-11-10, mục "Plan — chỉnh nội dung noti" trong `../../task-1474-comment-reply-noti.md`
**Trạng thái**: xong

Noti do app-api local tạo nằm trong DB staging, nên API staging (code cũ, chỉ đọc danh sách noti từ DB) trả về được noti mới cho FE local hiển thị.

## 1. Case

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| 1 | Nội dung mới | cần seed (API) | nhân sự `POST /v1/e-learning/comment` reply P1, nội dung thường | 200; noti mới: `title` = "Bình luận của bạn vừa được phản hồi đó!", `description` = "fullnameNo.1@nomail.com `<span ...>Teacher</span>` vừa phản hồi bình luận của bạn: [test] ...", `action = VIEW_CMT_REPLY`, `short_description` giữ nguyên |
| 2 | Escape HTML | cần seed (API) | nhân sự reply P1, nội dung `<p>[test] &lt;b&gt;dam&lt;/b&gt; &lt;img src=x onerror=alert(1)&gt;</p>` | `description` chứa `&lt;b&gt;`, `&lt;img`, không có thẻ `<b>`/`<img>` thật ngoài `<span>` của chip |
| 3 | Hiển thị trên trình duyệt | chỉ đọc | homepage local, login học viên, mở chuông → bấm noti case 1, 2 | popup chi tiết: tiêu đề mới, chip "Teacher" cạnh tên, case 2 hiện chữ `<b>dam</b>` dạng text, không hiện ảnh/không chạy script; nút "Xem cụ thể phản hồi", bấm mở `url` của noti; noti cũ action `MORE` vẫn hiện "Tìm hiểu thêm" |

## 2. Data

**Data cần tạo** (cần duyệt)
| Case | Cách tạo | Endpoint | Tạo gì |
|---|---|---|---|
| 1 | gọi API | `POST /v1/e-learning/comment` | 1 reply của nhân sự vào P1 + 1 dòng `public.notification` (side effect app-noti) |
| 2 | gọi API | `POST /v1/e-learning/comment` | 1 reply của nhân sự vào P1 + 1 dòng `public.notification` |
| 3 | — | — | không tạo; bấm noti trên giao diện sẽ cập nhật `seen_at`/`click_cta_at` của chính 2 noti test này qua API track của FE |

Tổng: 2 dòng `public.comment_v2`, 2 dòng `public.notification`. File rollback: `rollback.sql` cùng thư mục.

## 3. Các bước

1. Chạy app-api local, login nhân sự (không đổi data)
2. Gọi case 1 → 2, ghi id vào change log
3. Kiểm `SELECT title, description, action, url` của 2 noti mới
4. Dừng app-api local; chạy homepage local với `NEXT_PUBLIC_API` = staging; mở trình duyệt, login học viên, kiểm case 3
5. Dừng homepage local

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-10 03:49 UTC | case 1: nhân sự `fullnameno.1` reply P1 | `public.comment_v2` | 7211 | — | tạo mới |
| 2026-11-10 03:49 UTC | side effect case 1 (app-noti) | `public.notification` | 40997 | — | tạo mới |
| 2026-11-10 03:50 UTC | case 2: nhân sự reply P1, nội dung có HTML đã encode | `public.comment_v2` | 7212 | — | tạo mới |
| 2026-11-10 03:50 UTC | side effect case 2 (app-noti) | `public.notification` | 40998 | — | tạo mới |

## 5. Kết quả

| Case | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|
| 1 | tiêu đề mới, chip, `VIEW_CMT_REPLY`, mô tả ngắn giữ nguyên | reply 7211, noti 40997: `title` = "Bình luận của bạn vừa được phản hồi đó!", `description` = "fullnameNo.1@nomail.com `<span style=...>Teacher</span>` vừa phản hồi bình luận của bạn: [test] YP-1474 noi dung moi cua noti", `action = VIEW_CMT_REPLY`, `short_description` không đổi | đạt |
| 2 | nội dung HTML bị escape | reply 7212, noti 40998: phần nội dung lưu thành `&lt;b&gt;dam&lt;/b&gt; &lt;img src=x onerror=alert(1)&gt;`, chỉ có `<span>` của chip là thẻ thật | đạt |
| 3 | popup hiển thị đúng | homepage local (API staging), học viên `fullnameno.8`: danh sách hiện 2 noti với tiêu đề mới và nút "Xem cụ thể phản hồi"; popup chi tiết noti 40998 hiện chip "Teacher" nền cam cạnh tên, nội dung `<b>dam</b> <img src=x onerror=alert(1)>` hiện dạng chữ, không chạy script; bấm nút gọi mở tab mới tới `youpass.vn` (url của noti; browser pane chặn tab mới do agent bấm). Noti `MORE` cũ nằm sau nhiều trang nên không cuộn tới; diff FE giữ nguyên `MORE: "Tìm hiểu thêm"` | đạt |

## 6. Dọn data

Chưa chạy — 2 comment (7211, 7212) và 2 noti (40997, 40998) được giữ lại trên staging. Bấm noti trên giao diện đã cập nhật `seen_at` của noti 40998. Để xoá: chạy `rollback.sql` cùng thư mục bằng psql với biến trong `test-env/.env.dbstaging`.
