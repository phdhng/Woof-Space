# YP-1474 — Noti cho học viên khi nhân sự trả lời comment

## Tiến độ

Task: YP-1474 `[TASK][BE] Tạo noti trong danh sách cho học viên khi nhân sự trả lời comment của họ` · Repo/nhánh: app-api @ feat/1474-noti-reply-comment (app-noti chỉ đọc)

- [x] 1. Xác định task
- [x] 2. Đọc ngữ cảnh
- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — 8 phát hiện: sửa 4 (log status_code/elapsed_ms + body lỗi, kiểm role từ JWT trước, stripHTML 1 lần, chuyển helper cạnh SendZNS); giữ 3 (đọc lại cha để kiểm ACTIVE, không gộp helper tên hiển thị của code cũ, timeout 0 = vô hạn là giới hạn có sẵn của rest_service, config đã đặt 100000); 1 người dùng chốt giữ nguyên (chủ comment cha là nhân sự vẫn nhận noti)
- [x] 6. Test — local trỏ DB staging: case 0, 1, 1b, 2a, 2b, 3, 5 đạt; case 4 thuộc FE, không chạy; checklist 5 phần Lark do người dùng xác nhận đã thấy tin Lark (chi tiết `test-plans/2026-11-03-app-api-comment-reply-noti/plan.md`)
- [x] 7. Chốt

Đợt chỉnh nội dung noti (yêu cầu ngày 2026-11-10) · Repo/nhánh: app-api @ feat/1474-noti-reply-comment, homepage @ feat/1474-noti-reply-comment, fe @ feat/1474-noti-reply-comment

- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — không có lỗi nặng/trung bình; 2 điểm nhẹ giữ nguyên (role thiếu tên thì chip trống, tên người trả lời rỗng thì câu bắt đầu bằng chip — có từ trước)
- [x] 6. Test — BE local trỏ DB staging + homepage local trỏ API staging: nội dung mới, escape, popup đều đạt (chi tiết `test-plans/2026-11-10-noti-content/plan.md`)
- [x] 7. Chốt

Đợt chip Giáo viên/Admin + số noti chưa đọc + nút mở link (yêu cầu ngày 2026-11-10) · Repo/nhánh: app-api, app-noti, homepage, fe @ feat/1474-noti-reply-comment

- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — app-api chip: sửa line-height 18px, giữ 2 hằng nhãn theo yêu cầu; app-noti: không lỗi chặn, bỏ doc comment thừa, giữ helper ở `push_worker.go` cho diff nhỏ
- [x] 6. Test — chip: kiểm hiển thị ở homepage local; nút mở link: homepage và fe local, `window.open` chạy ngay trong sự kiện click trước request track, lượt bấm vẫn ghi `click_cta_at`; app-noti (số chưa đọc + SSE cho `home_listing_only`): kiểm qua test full luồng staging ngày 2026-11-19 (`test-plans/2026-11-19-staging-full-flow/plan.md`)
- [x] 7. Chốt

Đợt noti cho học viên đang theo dõi comment (yêu cầu ngày 2026-11-12) · Repo/nhánh: app-api @ feat/1474-noti-reply-comment

- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — không lỗi nặng; sửa 3: chủ comment cha đứng đầu danh sách target (app-noti dừng ở target lỗi đầu tiên), `Distinct().Pluck` gọn, hằng mới để khối const riêng; bỏ `replierID` khỏi danh sách loại trừ (query chỉ lấy END_USER nên người trả lời không lọt vào)
- [x] 6. Test — chỉ test app-api theo người dùng; local trỏ DB staging: case A, C đạt (chi tiết `test-plans/2026-11-12-app-api-reply-noti-followers/plan.md`)
- [x] 7. Chốt — commit 95efd1815, merge vào staging (1e09fb31f)

Đợt thu hồi noti khi xoá comment (yêu cầu ngày 2026-11-16) · Repo/nhánh: app-noti @ feat/1474-noti-reply-comment, base 8188400; app-api @ feat/1474-noti-reply-comment, base 95efd1815

- [x] 3. Plan đã duyệt — chưa thêm index `meta->>'comment_id'`
- [x] 4. Code
- [x] 5. Review — 2 vòng, không lỗi nặng; sửa: thu hồi lại sau khi gửi noti nếu reply đã bị xoá (race), gọi revoke ngay sau khi ghi status và cả khi xoá lại comment đã xoá (để thử lại được), goroutine dùng `context.Background()` thay vì context gin, dùng `commentRepo.GetIDsByConditions` thay hàm repo mới, đếm unread 1 query `GROUP BY user_id` + xoá cache + `PublishPipeline`, lọc `user_id IS NOT NULL`, bỏ nhánh lỗi không thể xảy ra của `json.Marshal`; giữ: hằng endpoint để khối riêng (tránh gofmt dàn lại khối cũ), `RevokeNotifications` chép khung `CreateNotification` (mới 2 chỗ gọi)
- [x] 6. Test — app-noti bản build tạm cổng 8081 + app-api local, DB staging, Redis/RabbitMQ container local: R1–R6 đạt (thu hồi khi xoá reply, khi học viên xoá comment cha, xoá lại không đổi gì, SSE đẩy số chưa đọc mới; chi tiết `test-plans/2026-11-16-revoke-noti-on-delete/plan.md`)
- [x] 7. Chốt — app-noti commit 4076d08 (staging qua nhánh `-into-staging` 01c6468, merge d28b13d); app-api commit 0b71ace56, merge vào staging c9745fc2d

Đợt lưu nguồn noti bằng cột `ref_type`/`ref_id` + review PR app-noti #25 (yêu cầu ngày 2026-11-18) · Repo/nhánh: app-noti @ feat/1474-noti-reply-comment, base 4076d08; app-api @ feat/1474-noti-reply-comment, base dcd6e7172

- [x] 3. Plan đã duyệt — `ref_id` kiểu `text`, backfill noti có `meta.comment_id`
- [x] 4. Code — script SQL qua agent migration-writer, build + vet 2 repo qua
- [x] 5. Review — sửa: script tách bước thêm cột (transaction ngắn, `lock_timeout`) khỏi backfill để không khoá bảng suốt lúc quét, ghi thứ tự release ở đầu script; bỏ: gán ref ở `BaseCreateAndSendNotification` (luồng ZNS tạo 1 dòng noti cho nhiều người nhận, không gắn nguồn theo từng người)
- [x] 6. Test — chạy script SQL trên DB staging (người dùng duyệt); app-noti bản tạm cổng 8081 + app-api local: tạo noti có ref, insert 1 lần; xoá reply thu hồi theo ref, SSE đẩy số mới, câu thu hồi dùng `idx_notification_ref` (chi tiết `test-plans/2026-11-18-notification-ref-columns/plan.md`)
- [x] 7. Chốt — app-noti commit 8f669cf, app-api commit fc241b86a; merge vào staging: app-noti 4217533 và ed11c9a (người dùng merge thẳng nhánh task), app-api 3bed02228; test full luồng staging F1–F5 đạt (`test-plans/2026-11-19-staging-full-flow/plan.md`); PR app-noti #25: trả lời và resolve 3 thread; mô tả 2 PR BE và mô tả task YP-1474 đã cập nhật

## Ngữ cảnh

- Nhân sự trả lời comment từ trang học viên (FE gửi `reference_url = location.href`). CMS `cms.youpass.vn` là Directus, không phải nơi trả lời comment.
- app-api đã ghi thẳng bảng `notification` (cùng DB với app-noti): `GrantSubscription` (`internal/repositories/subscription.go:24`) tạo noti `Action = MORE` cho học viên. `internal/services/notification.go` đọc danh sách, đếm chưa đọc từ DB, và sau khi seen/click thì cập nhật cache `sse:unread_count:<user_id>` + publish `{"unread_count":N}` lên kênh SSE `sse:user:<user_id>` (dòng 298-313).
- app-noti `home_listing_only` (`internal/services/zns.go:415-443`) chỉ insert bảng `notification`, không xoá/cập nhật cache unread count (TTL 7 ngày, `config/redis.go:21`). Chỉ `push_worker.go:283` mới xoá cache. Vì vậy gọi app-noti thì chuông có thể hiện số chưa đọc cũ tới khi cache hết hạn.

## Plan

**Phạm vi** (theo mô tả task)
- Nhân sự (role khác `END_USER`) trả lời comment gốc → tạo 1 noti cho chủ comment cha — từ task
- Bỏ qua khi người nhận trùng người trả lời — từ task
- Link = `ReferenceURL` của comment cha + `comment_id=<cha>&child_comment_id=<reply>` qua `buildCommentLarkURL` — từ task
- Nội dung theo chữ template 14 (title, short description, description có tên người trả lời + nội dung reply đã bỏ HTML, cắt ngắn) — từ task
- Lỗi tạo noti chỉ log, không làm lỗi đăng comment, không ảnh hưởng noti Lark — từ task
- Phần gọi app-noti dựng thành rest repo dùng chung (như Loyalty) để các task sau tạo noti qua app-noti — người dùng yêu cầu

**Cách tạo noti**
- Gọi app-noti `POST /internal/v1/notification` với `action = home_listing_only`, target `type = user_id`, `value = parent.UserId`, `notification` gồm `title`, `short_description`, `description`, `url`, `action = MORE`.
- Gọi qua rest repo theo pattern Loyalty (`pkg/rest_service`, không retry), không dùng `pkg/httpclient`: `httpclient` retry khi status không phải 2xx nên có thể tạo noti trùng, và hết retry vẫn trả `err = nil` khi 4xx/5xx.

**Thay đổi**
- `app-api/services/notification.go` — adapter hạ tầng — `NewNotificationApiService()`: host `config.Config.NotificationService.Host`, header `common.InternalSecretHeaders()`, timeout `notification_service.timeout` (100000 ms)
- `app-api/config/config.go`, `config/config.yaml` — config — thêm `notification_service.timeout` (ms, 100000), thay vì mượn `Telegram.Timeout` như Loyalty
- `app-api/common/const.go` — const — `ServiceNotification`, `TargetTypeUserID = "user_id"`, `ActionHomeListingOnly = "home_listing_only"`, chữ noti reply (title, short description, format description), độ dài cắt 100
- `app-api/cmd/app-api-service.go` — khởi động — `svr.SetRestService(common.ServiceNotification, ...)` như Loyalty. Không đăng ký ở `cmd/ai.go`: mode `ai` chỉ có route health và consumer AI, không gọi noti reply, đăng ký thêm chỉ khiến consumer AI không khởi động được khi thiếu config app-noti
- `app-api/internal/repositories/notification_rest.go` — rest repo — `NotificationRestRepository.CreateNotification(ctx, *models.NotificationRequestBody) (int, error)`: encode body, `Post` tới `common.NotificationEndpoint`, trả status code; status không phải 200/201 thì trả lỗi kèm status và tối đa 512 byte body
- `app-api/internal/services/base.go` — DI — field `notificationRest` + khởi tạo trong `NewService`
- `app-api/internal/services/notification.go` — service — `sendHomeListingNotification(ctx, userID string, noti models.CreateNotificationBody) (int, error)`, đặt cạnh `SendZNS`: dựng payload `home_listing_only` 1 target, gọi rest repo, trả status code để người gọi log. Hàm dùng chung cho các task sau
- `app-api/internal/services/comment.go` — service — `SendNotiStaffReplyComment(ctx, replierID, replierRoleID, reply)`: bỏ qua nếu không phải reply hoặc JWT không có role; kiểm role (`GetUserRoleByID`) trước, `END_USER` thì bỏ qua ngay để reply của học viên không tốn thêm query; lấy comment cha (`GetComment(*ParentId, COMMENT_ACTIVE)`, đọc lại để chắc cha còn ACTIVE lúc gửi); bỏ qua nếu `parent.UserId == replierID` hoặc cha không có `ReferenceURL`; lấy tên người trả lời (`newUserRepo.GetByID`, fallback FirstName LastName); nội dung lấy từ comment đã lưu (không đọc `request` vì goroutine Lark có thể sửa `request.Content` cùng lúc), `stripHTML`, cắt 100 rune + "..." (`utils.TruncateRunes` trong `pkg/utils/base.go`, vì `common.Truncate` cắt theo byte làm vỡ chữ tiếng Việt), chỉ có ảnh thì dùng `DefaultAttachmentsComment`; link `buildCommentLarkURL(*parent.ReferenceURL, reply)`; gọi `sendHomeListingNotification`; log `comment.reply_noti.sent` (Info) / `.skipped` (Warn, có `reason`) / `.failed` (Error, có `step`) kèm `comment_id`, `parent_id`, `replier_id`, `user_id`, `status_code`, `elapsed_ms`
- `app-api/pkg/utils/base.go` — tiện ích dùng chung — `TruncateRunes(text, max)`: giữ nguyên nếu ≤ max rune, dài hơn thì lấy max rune đầu + "..."
- `app-api/internal/handlers/comment.go` — handler — thêm nhánh độc lập trước chuỗi if Lark: reply (`createdComment.ParentId != nil`) → goroutine `SendNotiStaffReplyComment(notiCtx, profile.Id, profile.Role, createdComment)`, áp dụng mọi section. Lỗi chỉ log, không trả lỗi cho request. Nhánh Lark giữ nguyên

**Cách test**
- `gofmt -l`, `go build ./...`, `go vet ./...` (repo không có test tự động)
- Môi trường: local — token học viên + token nhân sự lấy từ `test-env/`
- Case theo checklist của task: (1) nhân sự reply → học viên có đúng 1 noti, link đúng; (2) học viên reply học viên / tự reply → không có noti; (3) link giữ `quiz_type`, `status`, `task` của trang học viên; (4) comment bị ẩn/xoá → do FE báo, BE chỉ kiểm link đúng id; (5) tạo noti lỗi → comment vẫn đăng, Lark vẫn gửi

**Câu hỏi mở**
- Chọn A hay B? → B: gọi app-noti. app-noti là service noti chung; task này là tính năng đầu tiên gọi app-noti để tạo noti, nên phần gọi phải dựng thành chỗ dùng chung cho các task sau
- Phần gọi app-noti dùng chung đặt ở lớp nào (rest repo như Loyalty / client trong `pkg/` / hàm trong service)? → Rest repo như Loyalty
- OTP (`otp.go` `sendNotification`) có chuyển sang chỗ gọi mới không? → Giữ nguyên OTP
- Cache unread count của app-noti không được làm mới khi `home_listing_only` → sửa ở app-noti, xem "Plan — số noti chưa đọc"
- Section `review_real_exam` đang đi nhánh Lark riêng, không qua nhánh role. Nhân sự reply ở section này có tạo noti không? → Có, mọi section: nhánh noti reply chạy độc lập với nhánh Lark
- Cha không có `ReferenceURL` (comment cũ) thì bỏ qua noti hay vẫn tạo noti không có link? → đề xuất bỏ qua + log Warn
- Cắt nội dung reply bao nhiêu ký tự? → 100 ký tự (rune) + "..."
- `icon`: dùng giá trị nào? Noti subscription đang không có icon → đề xuất để trống
- Môi trường test → Local
- Chủ comment cha là nhân sự (nhân sự trả lời nhân sự) có nhận noti không? → Có: gửi cho mọi chủ comment cha khác người trả lời, đúng quy tắc "người nhận là `parent.UserId`" của task

## Plan — chỉnh nội dung noti

**Phạm vi** (theo yêu cầu chỉnh nội dung)
- Tiêu đề: "Bình luận của bạn vừa được phản hồi đó!"
- Mô tả: "[Tên] [chip role] vừa phản hồi bình luận của bạn: [nội dung reply đã bỏ HTML, cắt 100 ký tự]". Giữ phần nội dung reply
- Chip role do BE nhúng thẳng vào `description` bằng HTML inline style (popup chi tiết noti render `description` qua `dangerouslySetInnerHTML`). Chỉ 2 loại, giống chip ở UI comment (`homepage/src/components/comment/comment.tsx`, `RoleImage`): role `TEACHER` → "Giáo viên" (icon `TeacherIconV2`, nền `#EEEEFB`, chữ `#5856D6`); mọi role nhân sự khác (OPS, ADMIN, CS…) → "Admin" (icon `AdminRoleIcon`, nền `#E5F9F9`, chữ `#00C7BE`)
- Nút "Xem cụ thể phản hồi": action mới, không đổi nhãn của `MORE` để các noti khác giữ "Tìm hiểu thêm"
- Mô tả ngắn giữ nguyên
- Escape HTML cho tên và nội dung reply trước khi đưa vào `description` — đề xuất thêm: `stripHTML` có `html.UnescapeString`, nên reply chứa `&lt;script&gt;` sẽ thành thẻ thật khi FE render description bằng HTML

**Thay đổi**
- `app-api/common/const.go` — const — sửa tiêu đề và format mô tả; thêm action `VIEW_CMT_REPLY`; 2 nhãn chip "Giáo viên"/"Admin" và 2 mẫu HTML chip có icon SVG
- `app-api/internal/services/comment.go` — service — dựng mô tả có chip "Giáo viên" (role TEACHER) hoặc "Admin" (role nhân sự khác), escape tên và nội dung bằng `html.EscapeString`, `Action = VIEW_CMT_REPLY`
- `homepage/src/components/home/modules/notification.tsx` — FE — thêm `VIEW_CMT_REPLY: "Xem cụ thể phản hồi"` vào `enumButton`
- `fe/src/components/layouts/header/notification.tsx` — FE — thêm `VIEW_CMT_REPLY: "Xem cụ thể phản hồi"` vào `enumButton`

**Thứ tự deploy**: FE (homepage, fe) trước BE. BE gửi `VIEW_CMT_REPLY` khi FE chưa có nhãn thì nút trong popup chi tiết trống chữ.

**Cách test**
- `gofmt`, `go build ./...`, `go vet` cho app-api; lint/build cho homepage và fe
- Local trỏ DB staging: nhân sự reply → kiểm `title`, `description` (chip, escape), `action = VIEW_CMT_REPLY`; reply có nội dung `&lt;b&gt;` để kiểm escape
- Trình duyệt: mở popup chi tiết noti ở homepage local, kiểm chip hiển thị và nút "Xem cụ thể phản hồi"

**Câu hỏi mở**
- Nhãn chip theo role? → TEACHER → "Giáo viên", role nhân sự khác → "Admin", giống UI comment
- Tên action mới? → `VIEW_CMT_REPLY`

## Plan — số noti chưa đọc

**Phạm vi** (theo yêu cầu "số trên chấm đỏ không tăng khi có noti reply")
- Chấm đỏ lấy số từ SSE của app-noti (`/v1/notifications/stream`): sự kiện `notification` cộng 1, `unread_count` đặt lại tổng. Luồng `home_listing_only` chỉ insert bảng `notification`, không xoá cache `sse:unread_count:<user_id>` (TTL 7 ngày) và không publish lên kênh `sse:user:<user_id>`, nên FE không nhận gì và số giữ giá trị cache cũ
- Sửa ở app-noti: sau khi insert ở `home_listing_only`, xoá cache số chưa đọc của người nhận và publish noti lên kênh SSE — dùng lại đúng phần luồng push (`batchInsertAndPublish`) đang làm. Cache bị xoá tự sinh lại khi FE kết nối SSE (đếm từ DB) hoặc khi app-api track `seen`/`click_cta`
- Luồng push campaign (`/v1/notifications/pushes`) không dùng cho noti reply: cần token quản trị ACL, template, danh sách người nhận từ CSV/Metabase, mỗi lần gửi tạo 1 bản ghi push

**Thay đổi**
- `app-noti/internal/services/push_worker.go` — service — tách phần xoá cache + publish SSE của `batchInsertAndPublish` thành `publishNewNotifications`
- `app-noti/internal/services/zns.go` — service — nhánh `home_listing_only` gom noti đã tạo, gọi `publishNewNotifications` (cả khi lỗi giữa chừng, cho các noti đã insert)

**Cách test**: `test-plans/2026-11-10-app-noti-unread-sse/plan.md`

## Plan — nút trên noti không mở link

- `ButtonAction` (homepage `src/components/home/modules/notification.tsx`, fe `src/components/layouts/header/notification.tsx`) gọi `window.open` sau `await trackAction`. Safari và mọi trình duyệt trên iOS (WebKit) chặn tab mở sau `await`, nên lần bấm đầu của mỗi noti không có phản hồi. Lỗi có sẵn, ảnh hưởng mọi loại noti
- Sửa: chuyển `window.open` lên trước `await trackAction`, giữ nguyên async/await; track xong mới tải lại trang danh sách

## Plan — noti cho học viên đang theo dõi comment

**Phạm vi** (theo yêu cầu ngày 2026-11-12)
- Nhân sự trả lời comment cha → ngoài chủ comment cha, các học viên (`END_USER`) khác có comment con ACTIVE trong thread cũng nhận noti, mỗi người 1 lần, không gửi lại cho chủ comment cha
- Nội dung cho người theo dõi: title "Bình luận mà bạn đang theo dõi vừa được phản hồi" (người dùng chốt); mô tả ngắn và mô tả đổi "bình luận của bạn" thành "bình luận mà bạn đang theo dõi", giữ chip và nội dung reply. Chủ comment cha giữ nội dung cũ
- Học viên trả lời thì vẫn không gửi noti cho ai

**Thay đổi**
- `common/const.go` — 3 hằng `CommentReplyFollowerNotification*`
- `internal/repositories/e_learning/comment.go` — repo — `ListChildUserIDsByRole`: `DISTINCT user_id` của comment con ACTIVE, join `directus_users` → `directus_roles` lọc `public_id`, loại trừ danh sách id (dùng index `comment_v2_parent_id`)
- `internal/services/notification.go` — `sendHomeListingNotification` nhận danh sách target
- `internal/services/comment.go` — `SendNotiStaffReplyComment` gửi 1 request app-noti nhiều target, chủ comment cha đứng đầu; lấy danh sách người theo dõi lỗi thì log Error và vẫn gửi cho chủ comment cha; log thêm `follower_count`

**Cách test**: `test-plans/2026-11-12-app-api-reply-noti-followers/plan.md`

## Plan — thu hồi noti khi xoá comment

**Phạm vi** (theo yêu cầu ngày 2026-11-16)
- Comment chuyển sang `status = 0` qua `PUT /v2/comments/:id` → noti trả lời comment sinh ra từ comment đó bị thu hồi (`notification.status = 0`, xoá mềm). Xoá comment cha thì thu hồi noti của mọi comment con trong thread
- Số noti chưa đọc của người bị thu hồi được đếm lại từ DB và đẩy ngay qua SSE (event `unread_count`); noti đã xem rồi thì số không đổi
- Đi qua app-noti bằng route HTTP nội bộ (người dùng chọn hướng A)
- Ai xoá cũng thu hồi; bật lại comment (`status = 1`) không khôi phục noti
- Noti ghi nguồn bằng 2 cột `notification.ref_type` (`text`, vd `comment`) và `ref_id` (`text`, id bản ghi nguồn), có index `(ref_type, ref_id)`; route thu hồi nhận `ref_type` + danh sách `ref_ids`, dùng chung cho tính năng khác sau này. Các noti trả lời comment trên staging từng lưu `meta.comment_id` đã được chuyển tay sang 2 cột mới (chạy 1 lần trên DB staging); production chưa có noti nào như vậy nên script không kèm bước chuyển này

**Thay đổi**
- app-noti `script/20261118_yp_1474_notification_ref.sql` — chỉ gồm câu chạy trên production: `ALTER TABLE notification ADD COLUMN ref_type text, ADD COLUMN ref_id text` (transaction ngắn, `lock_timeout`); `CREATE INDEX CONCURRENTLY idx_notification_ref ON notification (ref_type, ref_id) WHERE ref_type IS NOT NULL`. Chạy trên DB trước khi deploy app-noti
- app-noti `internal/models/zns.go`, `internal/schemas/zns.go` — `Notification` và `CreateNotificationBody` thêm `RefType`, `RefID`; `RevokeNotificationBody{RefType string binding:"required"; RefIDs []string binding:"required,min=1"}`
- app-noti `internal/handlers/zns.go` + `base.go` — `POST /internal/v1/notification/revoke`, middleware `InternalServiceAuthentication` như route tạo noti
- app-noti `internal/repositories/notification.go` — `RevokeByRef`: `UPDATE notification SET status = 0, updated_at = now() WHERE ref_type = ? AND ref_id IN (...) AND is_public = FALSE AND user_id IS NOT NULL AND status = 1 RETURNING user_id`; `CountUnreadByUsers`: đếm chưa đọc (cùng điều kiện với SSE) cho nhiều user bằng 1 query `GROUP BY user_id`
- app-noti `internal/services/zns.go` — nhánh `home_listing_only` lưu `ref_type`/`ref_id` và insert mọi noti 1 lần bằng `CreatesMultiple`; `RevokeNotificationsByRef`: thu hồi, xoá cache `GetCacheKeySSEUnreadCount` của các user bị ảnh hưởng, đếm lại rồi `PublishPipeline` `{"unread_count":N}` lên kênh SSE của từng user; xoá cache dùng chung hàm `invalidateUnreadCountCache` với `publishNewNotifications`; hằng `NotificationStatusRevoked = 0` ở `common/const.go`, `common.DistinctStrings` ở `common/utils.go`
- app-api `internal/services/comment.go` — `SendNotiStaffReplyComment` gửi `ref_type: "comment"`, `ref_id: "<id reply>"` cho mọi target, sau khi gửi (kể cả lỗi) đọc lại reply, đã inactive thì thu hồi; hàm mới `RevokeCommentReplyNotifications(ctx, commentID)`: lấy id comment + id các comment con bằng `commentRepo.GetIDsByConditions`, gọi app-noti, log `comment.reply_noti.revoked` / `.revoke_failed`; `UpdateComment` chạy `go RevokeCommentReplyNotifications(context.Background(), id)` ngay sau khi ghi `status = 0` và cả khi comment đã inactive từ trước (gọi lại được), lỗi không ảnh hưởng response
- app-api `internal/repositories/notification_rest.go` — `CreateNotification`, `RevokeNotifications` dùng chung hàm `post`
- app-api `internal/models/otp.go` — `CreateNotificationBody` thêm `RefType`, `RefID`; `RevokeNotificationRequestBody{RefType string; RefIDs []string}`; hằng `NotificationRefTypeComment = "comment"`
- app-api `common/const.go` — hằng `NotificationRevokeEndpoint`

**Cách test**: `test-plans/2026-11-16-revoke-noti-on-delete/plan.md`
- Môi trường: như các lần trước — app-noti local `rest-service` (DB staging, Redis và RabbitMQ container local) và app-api local trỏ DB staging, `NOTIFICATION_SERVICE__HOST` trỏ app-noti local; token login staging; test plan riêng cần duyệt
- Case: xoá reply của nhân sự → 2 noti (chủ comment, người theo dõi) `status = 0`, `unread_count` giảm; xoá comment cha → noti của mọi reply con bị thu hồi; xoá comment không có noti → không đổi gì; gọi route revoke thiếu secret → 401

**Thứ tự release**: chạy script SQL (thêm cột, tạo index) → deploy app-noti → deploy app-api. Phải deploy app-noti trước: app-api mới lên trước thì noti tạo ra không có `ref` và không thu hồi được. Deploy 2 repo sát nhau vì trong khoảng giữa app-api cũ gọi thu hồi theo `comment_ids` sẽ bị 400 (chỉ ghi log).

## Kết quả test

- Staging 2026-11-19 (app-api 3bed02228, app-noti ed11c9a): nhân sự trả lời tạo noti cho chủ comment và người theo dõi, có `ref_type`/`ref_id`, insert 1 lần, SSE đẩy noti và số chưa đọc tăng; học viên trả lời không tạo noti; xoá reply và học viên xoá comment cha đều thu hồi noti, SSE đẩy `unread_count` mới; xoá lại không đổi gì. Chi tiết: `test-plans/2026-11-19-staging-full-flow/plan.md`
- Test bổ sung trên commit `371747b1d` (local trỏ DB staging): test lại nhân sự reply sau khi sửa code đạt; học viên trả lời học viên và học viên tự trả lời không tạo noti; `GET /v1/notifications` của học viên trả đủ noti mới và `unread_count` khớp DB. Chi tiết: `test-plans/2026-11-04-app-api-comment-reply-noti/plan.md`
- Checklist 1 (bấm noti mở trang và popup Thảo luận) và checklist 4 (comment bị ẩn/xoá báo lỗi) cần FE, để QC kiểm trên staging sau khi deploy

- `gofmt -l` trên file đã sửa: sạch. `go build ./...`: qua. `go vet`: không có cảnh báo mới ở file đã sửa (cảnh báo có sẵn ở `invoice.go`, `pronunciation_service.go`)
- Gọi API local (DB staging, app-noti staging): nhân sự reply tạo đúng 1 noti cho học viên, link theo trang của comment cha, nội dung bỏ HTML và cắt 100 rune; học viên reply và tự reply không tạo noti; app-noti lỗi thì comment vẫn tạo, chỉ log Error. Chi tiết và id data test: `test-plans/2026-11-03-app-api-comment-reply-noti/plan.md`

## Ngoài phạm vi

- Handler `CreateComment` lỗi `GetUserRoleByID` thì trả lỗi dù comment đã tạo xong (hành vi có sẵn).
- File FE `comment-deeplink-modal-v2.tsx` mà task nhắc không có ở nhánh hiện tại của `fe` (main) và `homepage` (feat/upsell-pro) trên máy — có thể nằm ở nhánh khác.
- `SendZNS` (`internal/services/notification.go`, dùng ở CRM và payment cho ZNS khoá 84) và OTP vẫn gọi app-noti qua `pkg/httpclient` (retry, không kiểm status). Chưa chuyển sang `NotificationRestRepository`.
- Tạo comment ở local trỏ DB staging rất chậm (vài chục giây tới vài phút) do `refreshCommentListCache` chạy nhiều query dựng lại cache cả section. Hành vi có sẵn.
- Popup realtime ở góc khi có reply: chưa làm (task để ở "Cần xác nhận").
- Thu hồi noti chỉ đẩy `unread_count`; noti đã hiện trong danh sách đang mở trên FE vẫn còn tới khi tải lại (cần FE xác nhận có muốn event gỡ item không).
- `app-noti/app-context/app-security.md` chưa liệt kê route `POST /internal/v1/notification/revoke` trong bảng route nội bộ.
- Staging app-noti sau merge ed11c9a có thêm các commit của main chưa từng lên staging (upload CSV DigitalOcean v2, golang-jwt v5.2.2, k8s production, docs); luồng push CSV trên staging chưa kiểm lại env `DIGITAL_OCEAN_V2__*`.
- Định nghĩa "chưa đọc" của app-noti nằm ở 2 chỗ (`notification_sse.go` và `CountUnreadByUsers`); `notification_sse.go` có thể gọi chung repo.
- Bảng `notification` không có index `user_id`: COUNT chưa đọc quét cả bảng (có từ trước với SSE).
- `UpdateComment`: nếu cập nhật status comment con lỗi sau khi comment cha đã inactive, lần gọi lại rơi vào nhánh return sớm nên comment con giữ ACTIVE (có từ trước).

## Nhật ký

- 2026-11-03 — bước 1→3 — đọc task, code app-api/app-noti, viết plan, chờ duyệt — làm lại: không
- 2026-11-03 — bước 3 — người dùng chọn gọi app-noti thay vì ghi thẳng DB (đề xuất A), muốn dựng phần gọi dùng chung; hỏi thêm về pattern rest repo của Loyalty — làm lại: phần "Cách tạo noti" và "Thay đổi" viết lại sau khi chốt lớp
- 2026-11-03 — bước 3→4 — người dùng chọn rest repo như Loyalty, duyệt plan — làm lại: timeout app-noti đổi từ 10s (đề xuất) sang 100s
- 2026-11-03 — bước 4→5 — code xong, build qua; review 8 phát hiện, sửa 4, giữ 3, hỏi người dùng 1 (chủ comment cha là nhân sự) — làm lại: không
- 2026-11-03 — bước 5→6 — viết test plan local (ghi DB staging), chờ duyệt + chờ người dùng thêm tài khoản học viên và INTERNAL_SERVICE_SECRET — làm lại: không
- 2026-11-03 — bước 6→7 — test local trỏ DB staging: 7 case đạt, case 4 thuộc FE; script test ban đầu gửi sai form-data (curl `-F` đọc `<p>` thành file), sửa script rồi gọi lại — làm lại: tài khoản học viên đổi từ fullnameno.6 sang fullnameno.8 vì sai mật khẩu
- 2026-11-03 — bước 7 — người dùng chốt: nhân sự trả lời nhân sự vẫn gửi noti, không đổi code — làm lại: không
- 2026-11-04 — bước 7 — người dùng hỏi vì sao đăng ký client app-noti trong `cmd/ai.go`; mode `ai` không dùng, bỏ đi, build + vet qua — làm lại: gỡ phần đăng ký ở `cmd/ai.go`
- 2026-11-04 — bước 7 — người dùng yêu cầu chuyển hàm cắt chuỗi dùng lại được sang utils; chuyển `truncateRunes` thành `utils.TruncateRunes` trong `pkg/utils/base.go`, build + vet qua — làm lại: đổi vị trí hàm
- 2026-11-04 — bước 7 — người dùng tự xác nhận checklist 5 phần Lark: noti Lark cho CS vẫn gửi khi app-noti lỗi — làm lại: không
- 2026-11-04 — bước 6→7 — test bổ sung A, B, C trên commit `371747b1d`: 4 case đạt; checklist 1 (phần bấm noti) và 4 để QC kiểm trên FE — làm lại: không
- 2026-11-04 — bước 7 — tạo PR vào main theo yêu cầu người dùng: https://github.com/ielts-lms/app-api/pull/2987 (không tạo PR staging) — làm lại: không
- 2026-11-10 — bước 3 — người dùng yêu cầu chỉnh nội dung noti (tiêu đề, mô tả có chip role, nút riêng); chốt: chip BE nhúng HTML, giữ nội dung reply, mình làm cả FE, không đổi mô tả ngắn; viết plan, chờ duyệt và checkout nhánh FE — làm lại: không
- 2026-11-10 — bước 4→7 — code BE (tiêu đề, chip HTML, escape, action VIEW_CMT_REPLY) và FE (nhãn nút ở homepage, fe); review sạch; test BE + popup trên trình duyệt đạt; homepage main local lệch origin/main 1 merge commit nên tạo nhánh FE từ origin/main — làm lại: tên action đổi từ VIEW_REPLY sang VIEW_CMT_REPLY theo người dùng
- 2026-11-10 — bước 7 — commit + push FE, tạo PR vào main: https://github.com/ielts-lms/homepage/pull/387, https://github.com/ielts-lms/fe/pull/318; thay đổi BE (const.go, comment.go) chưa commit — làm lại: commit homepage bị commitlint chặn vì dòng body > 100 ký tự, xuống dòng lại
- 2026-11-10 — bước 7 — đưa lên môi trường staging theo yêu cầu: app-api commit 2f1e7b5f5 (push nhánh task, PR #2987 cập nhật) rồi merge nhánh vào staging (f9d563473, gỡ conflict const.go do thứ tự khối hằng khác nhau, giữ bản staging + thêm VIEW_CMT_REPLY); fe merge nhánh vào develop (51812d44c); homepage merge vào develop conflict ở .gitignore, layouts/wrap.tsx, hooks/use-auth.tsx, tsconfig.json do commit của main chưa có ở develop — đã huỷ merge, chưa push — làm lại: app-api đổi từ cherry-pick sang merge nhánh theo người dùng
- 2026-11-10 — bước 7 — homepage develop: người dùng tự gỡ conflict và merge nhánh task — làm lại: không
- 2026-11-10 — bước 7 — người dùng yêu cầu bỏ map nhãn chip `CommentReplyNotificationRoleLabels`, chip hiện thẳng mã role; sửa `const.go`, `comment.go`, build + vet qua; commit 5b1d3f639 (push nhánh task, PR #2987 cập nhật), merge nhánh vào staging (7205ca9b1, không conflict) và push — làm lại: đổi nhãn chip từ Operator/Admin/Teacher/CS sang mã role
- 2026-11-10 — bước 4→7 — người dùng đổi chip còn 2 loại "Giáo viên"/"Admin", có icon, giống UI comment; sửa `const.go`, `comment.go`, build + vet qua; code-reviewer: chỉnh line-height 18px cho khớp `.body-2`; kiểm hiển thị bằng cách gắn HTML chip mới vào popup noti ở homepage local (chip cao 22px, icon, màu đúng), chưa tạo noti thật; chưa commit — làm lại: nhãn Teacher đổi thành "Giáo viên" theo người dùng
- 2026-11-10 — bước 7 — test nút "Xem cụ thể phản hồi" ở homepage local (API staging): trên Chromium nút gọi `window.open` đúng `url`, trang đích mở popup comment qua `comment_id`; nghi Safari chặn tab vì `window.open` chạy sau `await trackAction` (homepage, fe `ButtonAction`), chờ người dùng xác nhận trình duyệt — làm lại: không
- 2026-11-10 — bước 3→4 — người dùng hỏi vì sao chấm đỏ không tăng; nguyên nhân ở `home_listing_only` của app-noti; người dùng chọn giữ `home_listing_only` và sửa ở app-noti; tạo nhánh app-noti `feat/1474-noti-reply-comment` từ origin/main theo yêu cầu; code xong, build + vet qua; test plan chờ duyệt — làm lại: không
- 2026-11-10 — bước 4→7 — sửa `ButtonAction` ở homepage, fe (mở tab trước, track sau); tsc không lỗi ở file sửa; test homepage local: đặt lại `click_cta_at = NULL` cho noti test 40997 rồi bấm, `window.open` chạy trong sự kiện click, track ghi lại `click_cta_at`; chưa thử trên Safari thật; FE chưa commit — làm lại: không
- 2026-11-10 — bước 7 — app-api commit abdbc6d73 (chip), push, merge vào staging (94c8ef333); app-noti commit 8188400, push, PR vào main https://github.com/ielts-lms/app-noti/pull/25; merge app-noti vào staging tạm dừng vì nhánh task (cắt từ main) kéo theo 10 commit của main chưa có trên staging (upload CSV DigitalOcean v2, bump golang-jwt, CI, k8s production) — đã huỷ merge local, chưa push, chờ người dùng chọn cách — làm lại: không
- 2026-11-10 — bước 7 — app-noti lên staging theo cách nhánh riêng: `feat/1474-noti-reply-comment-into-staging` cắt từ origin/staging, cherry-pick 8188400 (c63c236), build + vet qua, merge vào staging (bd3e6a0) và push; staging chỉ nhận 2 file `push_worker.go`, `zns.go` — làm lại: không
- 2026-11-10 — bước 7 — sửa nút mở link về dạng async/await (chỉ chuyển `window.open` lên trước `await trackAction`); commit homepage `ba1029208`, fe `1ca25e896`, push nhánh task; merge vào develop: homepage `d07e4e7b9` (merge lên `origin/develop`, nhánh develop local còn commit pull-merge chưa push nên không dùng), fe `0ba1158ab`; ESLint ở cả 2 repo lỗi cấu hình nên chưa lint — làm lại: không
- 2026-11-11 — bước 6 — test lại nút "Xem cụ thể phản hồi" với bản async/await: homepage local (nhánh develop có `d07e4e7b9`, API staging) và fe local (Vite, `.env` trỏ staging, dùng chung cookie đăng nhập trên localhost); mỗi lần đặt lại `click_cta_at = NULL` cho noti 40997 rồi bấm: `window.open` gọi đúng `url` (`child_comment_id=7211`), chạy trong sự kiện click (`navigator.userActivation.isActive = true`), `click_cta_at` được ghi lại (lần cuối 2026-11-11 03:29:20 UTC); cả 2 đạt. Tài khoản test chạm giới hạn 2 thiết bị, đã đăng xuất phiên cũ nhất theo người dùng duyệt. fe thiếu package `@react-oauth/google` trong node_modules, đã cài bằng npm `--no-save --legacy-peer-deps` (npm gỡ 7 package thừa không ai phụ thuộc, `yarn.lock` bị sửa đã khôi phục); chưa thử Safari/iOS thật — làm lại: không
- 2026-11-11 — bước 7 — tạo PR vào main cho bản sửa nút mở link: homepage https://github.com/ielts-lms/homepage/pull/399, fe https://github.com/ielts-lms/fe/pull/326; app-noti dùng PR đã có https://github.com/ielts-lms/app-noti/pull/25 — làm lại: không
- 2026-11-12 — bước 3→6 — người dùng yêu cầu khi nhân sự trả lời comment cha thì các học viên khác có comment con trong thread cũng nhận noti, title "Bình luận mà bạn đang theo dõi vừa được phản hồi"; sửa app-api (const, repo `ListChildUserIDsByRole`, `sendHomeListingNotification` nhận danh sách target, `SendNotiStaffReplyComment`), build qua, code-reviewer không lỗi nặng; test app-api local trỏ DB staging: case A (2 noti đúng nội dung từng người), case C (không noti) đạt; data test 7215, 7216, 41096, 41097 giữ lại, có `rollback.sql`; chưa commit — làm lại: lúc đầu hiểu nhầm là học viên trả lời nhau cũng gửi noti, người dùng đính chính
- 2026-11-12 — bước 7 — app-api commit 95efd1815 (noti cho người theo dõi), push nhánh task (PR #2987 cập nhật), merge nhánh vào staging (1e09fb31f, không conflict, build qua) và push — làm lại: không
- 2026-11-12 — bước 6 — QC báo nhân sự role TEACHER trả lời comment không có noti (reply 7222 của `quyenltv191@gmail.com` vào 7209); test lại trên staging bằng `fullnameno.1` (TEACHER) reply 7198: reply 7223, noti 41151 (chủ comment) và 41152 (người theo dõi) đúng nội dung, chip "Giáo viên" — đạt. Case của QC: tài khoản vừa được thao tác ở trang role END_USER trên Directus lúc 08:44 UTC, reply lúc 08:47 UTC bằng token cũ có claim `role` END_USER nên bị bỏ qua; cần đăng xuất, đăng nhập lại rồi thử. Test plan `test-plans/2026-11-12-staging-teacher-reply-noti/`, data giữ lại, có `rollback.sql` — làm lại: không
- 2026-11-16 — bước 2→3 — người dùng yêu cầu khi teacher/admin xoá comment thì xoá luôn noti đã gửi và giảm số noti chưa đọc; đã so 2 hướng (A: route nội bộ ở app-noti, B: app-api ghi thẳng bảng `notification`), người dùng chọn A; viết plan "thu hồi noti khi xoá comment", chờ duyệt và chờ checkout app-api (đang ở `feature/tracking-log-error-system`) — làm lại: người dùng hỏi sao không gọi thẳng hàm của app-noti, đã giải thích 2 service khác process nên cần route HTTP
- 2026-11-16 — bước 3→4 — người dùng duyệt plan (chưa thêm index), test làm như các lần trước (app-noti local với Redis/RabbitMQ container local, app-api local trỏ DB staging); code xong phần app-noti (hằng `NotificationStatusRevoked`, `RevokeNotificationBody`, repo `RevokeByCommentIDs` + `CountUnread`, service `RevokeCommentNotifications`, route `POST /internal/v1/notification/revoke`), build qua, `go vet ./internal/...` qua (lỗi vet có sẵn ở `common/utils.go`); dừng chờ checkout app-api (vẫn ở `feature/tracking-log-error-system`) — làm lại: không
- 2026-11-16 — bước 4→5 — người dùng cho phép tự checkout app-api (cây sạch); code app-api; review 2 vòng (logic, bảo mật + dữ liệu, chất lượng; vòng 2 cho khối sửa), sửa các phát hiện xác nhận, build + vet file đã sửa qua ở cả 2 repo; soạn test plan `test-plans/2026-11-16-revoke-noti-on-delete/plan.md` chờ duyệt — làm lại: không
- 2026-11-16 — bước 6 — người dùng giữ thiết kế hiện tại (đã cân nhắc hàm xoá chung theo id noti / theo meta, để sau), mở Docker; chạy test plan R1–R6 đều đạt; data test 7225–7227, 41301–41303 giữ lại, có `rollback.sql` — làm lại: script nạp `.env` bỏ sót dòng cuối không có xuống dòng (`INTERNAL_SERVICE_SECRET`) nên lần đầu app-noti trả 401, đã sửa script
- 2026-11-16 — bước 7 — app-noti commit 4076d08, push nhánh task (PR #25 cập nhật), cherry-pick sang `feat/1474-noti-reply-comment-into-staging` (01c6468), merge vào staging d28b13d và push; app-api commit 0b71ace56, push nhánh task (PR #2987 cập nhật), merge vào staging c9745fc2d (không conflict, build qua) và push; repo app-api để ở nhánh task (trước đó ở `feature/tracking-log-error-system`) — làm lại: không
- 2026-11-18 — review PR app-api #2987 — 8 comment của be-bot-yp: sửa 4 (timeout app-noti 10000, gom 2 hàm gọi app-noti vào `post` và bỏ `ctx` không dùng, `db = db.Where`, gofmt `const.go`) ở commit dcd6e7172 (đã push nhánh task, chưa merge staging); trả lời #1 (deploy app-noti trước, ghi khi nhờ release), #3 (EXPLAIN staging dùng `comment_v2_parent_id`, 0.49 ms, tối đa 3 người theo dõi/thread), #2 (cập nhật mô tả YP-1474 trên You-ra phần gửi noti cho người theo dõi); resolve 7 thread, giữ #5 (lấy role 2 lần) để người review đọc giải thích; PR app-noti #25 không có comment; chưa test lại bằng gọi API sau khi gom hàm, mới build qua — làm lại: không
- 2026-11-18 — bước 3 — review PR app-noti #25 (3 comment: index cho thu hồi, tách hàm xoá cache, gom insert); sửa #3, #4 chưa push; người dùng chọn thay `meta.comment_id` bằng 2 cột `ref_type`/`ref_id` có index chung, `ref_id` kiểu text, có backfill; ghi plan — làm lại: không
- 2026-11-18 — bước 4→5 — code xong ref_type/ref_id ở 2 repo + script SQL; review: tách transaction thêm cột khỏi backfill; staging có 3 noti mang `meta.comment_id` (41301–41303); dừng chờ người dùng duyệt chạy script trên DB staging và mở Docker — làm lại: không
- 2026-11-18 — bước 6→7 — người dùng duyệt chạy script SQL trên DB staging và mở Docker; chạy script (UPDATE 3, index hợp lệ), test S, V1, T1, T2 đạt; app-noti commit 8f669cf, app-api commit fc241b86a, push nhánh task; trả lời + resolve 3 thread PR app-noti #25; chưa merge staging — làm lại: lần đầu Docker Desktop chưa chạy hẳn, người dùng mở lại
- 2026-11-19 — bước 7 — merge staging: lần đầu git SSH bị chặn vì tài khoản chưa bật 2FA theo yêu cầu tổ chức, người dùng bật xong; app-noti cherry-pick 8f669cf sang `feat/1474-noti-reply-comment-into-staging` (90672c9), merge vào staging 4217533; app-api merge nhánh task (dcd6e7172, fc241b86a) vào staging 3bed02228, conflict 1 dòng ở `common/const.go` (giữ thêm `NotificationRefTypeComment`), build qua — làm lại: không
- 2026-11-19 — bước 6 — test full luồng trên staging (người dùng duyệt): backfill chạy lại `UPDATE 0`, route thu hồi không secret 401, nhân sự reply 7229 tạo noti 41450/41451 đúng nội dung nhưng chưa có `ref_type`/`ref_id` (còn `meta.comment_id`, insert từng noti) → staging chưa chạy bản mới; CircleCI `build-dockerimage-staging` của app-noti 4217533 failure, app-api 3bed02228 pending; dừng trước F2–F5 — làm lại: không
- 2026-11-19 — bước 6 — test lại staging sau khi người dùng build lại: backfill lần 2 chuyển 41450, 41451; reply 7230 tạo 41452/41453 không có `meta` (app-api mới) nhưng cũng không có `ref` và insert từng noti (app-noti vẫn cũ, CircleCI 4217533 vẫn failure) — đúng tình huống app-api lên trước app-noti; điền tay ref cho 41452/41453; dừng trước F2–F5 — làm lại: không
- 2026-11-19 — bước 6 — người dùng báo app-noti staging build xong; test F1 lần 3: reply 7231 tạo 41454/41455 vẫn không có `ref`, insert từng noti → app-noti staging vẫn bản cũ; điền tay ref cho 41454/41455; dừng — làm lại: không
- 2026-11-19 — bước 6 — người dùng pull tay code app-noti staging; test F1 lần 4: reply 7232 tạo 41456/41457 vẫn không có `ref`, insert từng noti → `rest-service` app-noti staging vẫn chạy bản cũ; điền tay ref; dừng — làm lại: không
- 2026-11-19 — bước 6 — app-noti staging chạy bản mới sau khi người dùng merge thẳng nhánh task vào staging (ed11c9a) và build lại; test full luồng staging F1–F5 đạt (noti có ref, insert 1 lần, F2 không noti, xoá reply và xoá comment cha đều thu hồi, SSE đẩy số chưa đọc, xoá lại không đổi gì); data test 7229–7236, 41450–41460 giữ lại, có rollback.sql. Lưu ý: merge ed11c9a kéo theo các commit của main chưa có trên staging (upload CSV DigitalOcean v2, golang-jwt v5.2.2, k8s production, docs app-context) — làm lại: không
- 2026-11-19 — bước 7 — dọn mục "Cần xác nhận" trên mô tả YP-1474 (You-ra), chỉ giữ câu popup realtime; đồng bộ doc task (merge staging, kết quả test staging) — làm lại: không
- 2026-11-19 — script SQL bỏ bước chuyển `meta.comment_id` (đã chạy trên staging, production không có dữ liệu cần chuyển), chỉ giữ thêm cột + index; cập nhật mô tả PR app-noti #25, mô tả YP-1474, doc task; sửa script trên nhánh task app-noti, chưa commit — làm lại: người dùng yêu cầu script chỉ chứa câu chạy trên production
- 2026-11-19 — bỏ phần rollback khỏi script SQL (cột mới nullable, app-noti cũ vẫn chạy được nếu phải quay lui) — làm lại: không
- 2026-11-19 — bước 7 — app-noti commit 1f48a5d (script SQL chỉ còn thêm cột + index), push nhánh task, merge thẳng nhánh task vào staging a3ea6af (không conflict) và push — làm lại: không
