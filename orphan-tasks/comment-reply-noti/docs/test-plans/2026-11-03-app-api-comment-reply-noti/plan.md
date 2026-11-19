# Test plan — app-api — noti khi nhân sự trả lời comment (local, ghi DB staging)

**Ngày**: 2026-11-03 · **Base URL**: app-api local `http://localhost:8080` (`go run main.go server --start`, nhánh `feat/1474-noti-reply-comment`, chưa commit) · app-noti: staging (`notification_service.host` trong `config.yaml`)
**Tài khoản test**: nhân sự = `fullnameno.1@nomail.com` (role `TEACHER`, biến `LOCAL_TEST_ACCOUNT`); học viên = `fullnameno.8@nomail.com` (role `END_USER`, biến `LOCAL_TEST_STUDENT_ACCOUNT` trong `test-env/.env.local`)
**Nguồn kỳ vọng**: checklist của task YP-1474 + plan trong `../../task-1474-comment-reply-noti.md`
**Trạng thái**: xong

App-api local trỏ DB staging dùng chung, app-noti staging cũng ghi vào DB đó. Vì vậy mọi comment và noti tạo ra trong lần test này đều nằm trên staging.

## 1. Case

Chung cho mọi request tạo comment: `POST /v1/e-learning/comment` (form-data), `section = writing_ai_task_1` (section trang Writing đang dùng trên staging), `reference_url = https://youpass.vn/luyen-thi/ielts/writing?quiz_type=quiz&status=unfinished&task=1`, nội dung có tiền tố `[test]`.

| # | Case | Loại | Request | Kỳ vọng |
|---|---|---|---|---|
| 0 | Học viên tạo comment gốc P1 (data cho case 1, 3) | cần seed (API) | POST, token học viên | 200, có id P1 |
| 1 | Nhân sự trả lời P1 | cần seed (API) | POST `parent_id = P1`, token nhân sự, `reference_url` = trang khác (`https://youpass.vn/luyen-thi/ielts/reading`) | 200; log `comment.reply_noti.sent` `status_code` 200; bảng `notification` có đúng 1 dòng mới cho user học viên, title/short description đúng chữ, description "<tên nhân sự> vừa phản hồi comment của bạn: [test]...", `action = MORE` |
| 3 | Link noti | chỉ đọc (kiểm noti của case 1) | `SELECT url` | `url` = `reference_url` của P1 (giữ `quiz_type`, `status`, `task`, không phải trang reading của reply) + `child_comment_id=<reply>&comment_id=P1` |
| 1b | Nội dung dài > 100 ký tự có dấu tiếng Việt và HTML | cần seed (API) | POST reply cho P1, token nhân sự, content `<p>[test] ...</p>` dài 150 ký tự | description cắt đúng 100 rune + "...", không có thẻ HTML, không vỡ chữ |
| 2a | Học viên trả lời comment của người khác | cần seed (API) | Nhân sự tạo comment gốc P2; học viên reply P2 | 200; không có noti mới cho chủ P2 |
| 2b | Tự trả lời comment của mình | cần seed (API) | Nhân sự reply P2 (P2 của chính nhân sự) | 200; log không có `sent`; không có noti mới |
| 4 | Comment cha bị ẩn | — | không chạy | FE xử lý thông báo "không tìm thấy", BE chỉ cần link đúng id (đã kiểm ở case 3) |
| 5 | app-noti lỗi | cần seed (API) | Chạy app-api local với `notification_service.host` trỏ cổng không có service (`http://localhost:1`) qua biến môi trường `NOTIFICATION_SERVICE__HOST=http://localhost:1` lúc chạy (viper `AutomaticEnv`), không sửa file; nhân sự reply P1 | 200, comment vẫn tạo; log `comment.reply_noti.failed` `step = create_notification`; không có noti mới. Lark: request vẫn trả 200 và nhánh Lark không bị chặn (nhân sự reply không gửi Lark theo code hiện tại) |

## 2. Data

**Data có sẵn dùng để test (chỉ đọc)**
| Case | Query tìm | Bản ghi chọn |
|---|---|---|
| — | `select section, count(*) from public.comment_v2 where reference_url like '%luyen-thi/ielts/writing%' group by 1` | section `writing_ai_task_1` (74 comment) — chỉ lấy tên section, không đụng comment có sẵn |

**Data cần tạo** (cần duyệt)
| Case | Cách tạo | Endpoint | Tạo gì, vì sao data có sẵn không dùng được |
|---|---|---|---|
| 0 | gọi API | `POST /v1/e-learning/comment` | 1 comment gốc P1 của học viên test — reply vào comment của học viên thật sẽ gửi noti cho người thật |
| 1, 1b, 5 | gọi API | `POST /v1/e-learning/comment` | 3 reply của nhân sự test vào P1 |
| 1, 1b | (side effect của app-noti) | — | 2 dòng `public.notification` cho học viên test |
| 2a, 2b | gọi API | `POST /v1/e-learning/comment` | 1 comment gốc P2 của nhân sự test + 1 reply của học viên + 1 reply của nhân sự |

Tổng: 7 dòng `public.comment_v2`, 2 dòng `public.notification`. Không seed thẳng DB.

File rollback: `rollback.sql` cùng thư mục, điền id sau khi chạy (`DELETE ... WHERE id IN (...)` theo id cụ thể).

## 3. Các bước

1. Người dùng thêm `INTERNAL_SERVICE_SECRET` (khớp app-noti staging) vào `.env` của app-api. Thiếu secret thì app-noti trả 401 và case 1 chỉ kiểm được nhánh lỗi
2. Chạy app-api local
3. Login nhân sự và học viên (không đổi data)
4. Gọi case 0 → 1 → 1b → 2a → 2b, ghi id vào change log sau mỗi lần gọi
5. Kiểm: `SELECT id, user_id, title, short_description, description, url, action, status FROM public.notification WHERE user_id = <học viên test> AND created_at > <thời điểm bắt đầu>`; log app-api lọc `comment.reply_noti`
6. Chạy lại app-api với host app-noti hỏng, gọi case 5, kiểm như bước 5
7. Dừng app-api local

## 4. Change log

| Thời điểm | Hành động | Bảng/collection | Id bản ghi | Trước (khi sửa) | Sau |
|---|---|---|---|---|---|
| 2026-11-03 08:20 UTC | case 0: học viên `fullnameno.8` tạo comment gốc P1 (`POST /v1/e-learning/comment`) | `public.comment_v2` | 7198 | — | tạo mới |
| 2026-11-03 08:21 UTC | case 2a: nhân sự `fullnameno.1` tạo comment gốc P2 | `public.comment_v2` | 7199 | — | tạo mới |
| 2026-11-03 08:21 UTC | case 1: nhân sự reply P1 | `public.comment_v2` | 7200 | — | tạo mới |
| 2026-11-03 08:21 UTC | case 1b: nhân sự reply P1 (nội dung dài) | `public.comment_v2` | 7201 | — | tạo mới |
| 2026-11-03 08:21 UTC | side effect case 1b (app-noti) | `public.notification` | 40639 | — | tạo mới |
| 2026-11-03 08:21 UTC | side effect case 1 (app-noti) | `public.notification` | 40640 | — | tạo mới |
| 2026-11-03 08:22 UTC | case 2a: học viên reply P2 | `public.comment_v2` | 7202 | — | tạo mới |
| 2026-11-03 08:24 UTC | case 2b: nhân sự tự reply P2 (response 400 do mạng tới DB, comment vẫn tạo) | `public.comment_v2` | 7203 | — | tạo mới |
| 2026-11-03 08:25 UTC | case 5: nhân sự reply P1, app-noti hỏng | `public.comment_v2` | 7204 | — | tạo mới |

## 5. Kết quả

**Môi trường**: app-api local (nhánh `feat/1474-noti-reply-comment`, chưa commit) trỏ DB staging; app-noti staging. Case 5 chạy lại app-api với `NOTIFICATION_SERVICE__HOST=http://localhost:1`.

| Case | Request | Kỳ vọng | Thực tế | Kết quả |
|---|---|---|---|---|
| 0 | học viên tạo P1 | 200, có id | 200, id 7198 | đạt |
| 1 | nhân sự reply P1 từ trang reading | 200, 1 noti cho học viên | 200, reply 7200; noti 40640 cho học viên, title/short description đúng chữ, description "fullnameNo.1@nomail.com vừa phản hồi comment của bạn: [test] YP-1474 giáo viên trả lời" (đã bỏ HTML), `action = MORE`, `status = 1`, `is_public = false` | đạt |
| 3 | link của noti case 1 | trang của P1 + `child_comment_id` + `comment_id` | `https://youpass.vn/luyen-thi/ielts/writing?quiz_type=quiz&status=unfinished&task=1&child_comment_id=7200&comment_id=7198` — giữ `quiz_type`, `status`, `task`, không lấy trang reading của reply | đạt |
| 1b | nhân sự reply P1, nội dung HTML 150+ ký tự có dấu | cắt 100 rune + "..." | noti 40639: phần nội dung đúng 100 rune + "...", UTF-8 hợp lệ, không còn thẻ HTML | đạt |
| 2a | học viên reply P2 của nhân sự | không có noti | reply 7202, không có noti mới | đạt |
| 2b | nhân sự tự reply P2 | không có noti | reply 7203 được tạo, không có noti mới. Response 400 vì `GetUserRoleByID` của nhánh Lark có sẵn lỗi mạng tới DB (`no route to host`, latency 236s) — hành vi có sẵn, xem "Ngoài phạm vi" của doc task | đạt (phần noti) |
| 4 | comment cha bị ẩn | FE xử lý | không chạy | chưa chạy |
| 5 | app-noti không kết nối được | 200, comment tạo, log failed, không noti | 200, reply 7204; log Error `comment.reply_noti.failed` `step=create_notification` `status_code=0` `elapsed_ms=8`; không có noti mới | đạt |

Log `comment.reply_noti.sent` (Info) không thấy ở local vì `.env` không đặt `ENVIRONMENT`/`LOG_LEVEL`, logger ở level warn; xác nhận noti tạo thành công bằng `SELECT` bảng `notification`.

Chưa kiểm: chuông/số chưa đọc trên FE (ngoài phạm vi, xem doc task), hiển thị noti trên giao diện.

## 6. Dọn data

Chưa chạy — 7 comment (7198–7204) và 2 noti (40639, 40640) được giữ lại trên staging. Để xoá: chạy `rollback.sql` cùng thư mục bằng psql với biến trong `test-env/.env.dbstaging`.
