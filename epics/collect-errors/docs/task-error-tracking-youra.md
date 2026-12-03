# Màn Errors tracking trên You-ra

Mang màn error tracking của CRM (`crm-ielts1984`, `src/modules/error-tracking`, nhánh `feature/tracking-log-error-system`)
sang You-ra, thêm mục "Errors tracking" vào thanh menu trái. Màn CRM giữ nguyên.

## Tiến độ

Task: chưa có mã You-ra · Repo/nhánh: `you-ra` @ `feat/error-tracking`, base 810711a; `you-ra-api` @ `feat/error-tracking`, base 9a8ea8b; `app-api` @ `feat/1770-classify-backend-errors`, base a51ed08ac

- [x] 1. Xác định task
- [x] 2. Đọc ngữ cảnh
- [x] 3. Plan đã duyệt
- [x] 4. Code
- [x] 5. Review — 2 nhóm, đã xử lý
- [x] 6. Test — API, màn hình, ghi trạng thái/bot, cron local; còn replay
- [ ] 7. Chốt

## Plan

**Phạm vi** (theo yêu cầu người dùng)
- You-ra có màn Errors tracking giống CRM: thống kê, danh sách pattern, chi tiết pattern, các lần lỗi, chi tiết 1 lần lỗi, replay,
  đổi trạng thái, nhờ bot fix.
- Thêm mục "Errors tracking" vào menu trái của You-ra.
- Mọi thành viên You-ra đều xem và thao tác được.
- Màn `/error-tracking` của CRM giữ nguyên, vẫn dùng JWT + ACL.

**Cách gọi API**
- app-api: nhóm route CRM `/v1/error-tracking/*` nhận 2 cách xác thực, theo đúng kiểu `FileUploadAuthentication` đang có:
  - Có header `X-Internal-Secret` → phải khớp `INTERNAL_SERVICE_SECRET`, đúng thì cho qua không kiểm ACL, sai thì 401 (không rơi
    xuống nhánh JWT).
  - Không có header → JWT + ACL như cũ (`VIEW_ERROR_TRACKING`, `MANAGE_ERROR_TRACKING`).
- you-ra-api (NestJS) giữ secret và chuyển tiếp, đúng kiến trúc FE gọi BE của You-ra; secret không xuống trình duyệt:
  - Module `src/modules/error-tracking` (controller + service + DTO), route `/error-tracking/...` (`GET stats`, `GET issues`,
    `GET/PATCH issues/:id`, `GET issues/:id/events`, `POST issues/:id/bot`, `GET events/:id`). Guard toàn cục `JwtAuthGuard` +
    `ActiveGuard` lo xác thực và chặn user chưa ACTIVE; chặn thêm tài khoản "Internal Service".
  - Client gọi app-api ở `src/integrations/app-api/` (theo `docs/architecture.md`: wrapper dịch vụ ngoài nằm ở `integrations`),
    gắn `X-Internal-Secret`, timeout 15 giây, không đi theo redirect.
  - Service kiểm id (issue 32 hex, event 24 hex), DTO cho query và body, gửi `X-Error-Actor` = tên user (rỗng thì email), log
    khi app-api lỗi; app-api trả 401/403/5xx → 502, 4xx khác chỉ giữ `message`, `error_code`.
  - Env mới của you-ra-api: `APP_API_URL` (domain app-api), `APP_API_SECRET_KEY` (bằng `INTERNAL_SERVICE_SECRET` của app-api).
- You-ra FE gọi `/error-tracking/...` qua `apiJson` tới you-ra-api như mọi tính năng khác.
- File replay tải thẳng từ link đã ký trong `replay_url`, không qua proxy.

**Thay đổi**
- `app-api/middleware/` — middleware mới "internal secret hoặc ACL" cho nhóm route CRM error tracking.
- `app-api/internal/handlers/base.go` — nhóm route `/v1/error-tracking` (CRM) dùng middleware mới.
- `app-api/internal/handlers/error_tracking*.go` — lấy người thao tác từ JWT hoặc từ `X-Error-Actor` (nhánh secret).
- `you-ra-api/src/integrations/app-api/` — client gọi app-api (secret, timeout, không redirect).
- `you-ra-api/src/modules/error-tracking/` — controller, service, DTO; `src/app.module.ts`, `src/common/constants/index.ts`,
  `.env.example`.
- `you-ra/app/error-tracking/...` hoặc nhánh trong `app/(main)/[...params]` — màn danh sách và chi tiết pattern, theo cách routing
  You-ra đang dùng.
- `you-ra/app/components/error-tracking/`, `app/hooks/`, `app/lib/api/error-tracking.ts` — chuyển component, hook SWR, types,
  hàm format từ CRM; component Radix/shadcn của CRM (Button, Select, Tabs, Tooltip, Skeleton, Input, toast, phân trang) viết lại
  bằng Tailwind và component sẵn có của You-ra.
- `you-ra/app/components/workspace/WorkspaceSidebar.tsx` — mục "Errors tracking" (cả dạng thu gọn chỉ icon).
- `you-ra/package.json` — thêm `recharts` (biểu đồ), `rrweb-player` (replay).
- Không mang mock data và test vitest của CRM (You-ra không có test runner).

**Cách test**
- app-api local nối Mongo staging: gọi `/v1/error-tracking/stats` với `X-Internal-Secret` đúng / sai / không có header (JWT + ACL
  như cũ).
- You-ra local trỏ you-ra-api local (Postgres bằng `docker-compose.yml` của you-ra-api) trỏ app-api local: đăng nhập, mở menu
  Errors tracking, thử lọc, phân trang, chi tiết, đổi trạng thái, xem replay nếu có; gọi khi chưa đăng nhập → 401. Build + lint.

**Câu hỏi mở**
- Gọi bằng secret thì không có user app-api → lưu tên người dùng You-ra (header `X-Error-Actor`, chỉ nhận khi secret đúng) vào
  `resolved_by` và `bot.requested_by`; gọi bằng JWT (CRM) vẫn lưu user id app-api (người dùng chốt).
- Nhánh app-api → `feat/1770-classify-backend-errors` (người dùng chốt). Nhánh You-ra → tạo mới `feat/error-tracking` từ `main`.
- Đặt phần chuyển tiếp ở you-ra-api thay vì route server Next.js của FE, cho đúng kiến trúc FE/BE tách riêng của You-ra (người dùng chốt); nhánh you-ra-api → tạo mới `feat/error-tracking` từ `main`.

## Kết quả test

- app-api: `go build ./...`, test `middleware`, `internal/handlers` qua.
- app-api local (Mongo error tracking staging), gọi `/v1/error-tracking`: không header → 401 `token_not_found`; secret sai → 401 (GET và PATCH); secret đúng → stats, issues 200; PATCH / POST bot thiếu `X-Error-Actor` → 400; PATCH có actor, issue không tồn tại → 404; `/internal/error-tracking` chỉ có secret → 401.
- you-ra: `tsc --noEmit`, lint file mới, `npm run build` qua. you-ra-api: `tsc --noEmit`, `npm run build` qua (repo không có lint script).
- you-ra-api local (Postgres bằng `docker-compose.yml` của repo, schema đồng bộ bằng `prisma db push`) trỏ app-api local: không token / token giả → 401; tài khoản `PENDING` → 403 (`ActiveGuard`), chuyển `ACTIVE` → 200; id sai định dạng → 400, màn chi tiết báo không tìm thấy; "Đã xử lý" từ You-ra → `resolved_by` là tên user You-ra ("Hoàng Long Phạm"), "Mở lại" trả về `unresolved` như ban đầu.
- You-ra local, đăng nhập Google: màn danh sách (thẻ thống kê, biểu đồ, breakdown, bảng lỗi), chi tiết pattern (khung bot hiện "Nhờ thủ công"), danh sách lần lỗi và phân trang (giữ lần lỗi đang xem khi đổi trang, `?event=` ghi vào URL), chi tiết lần lỗi; menu "Errors tracking" nằm dưới Tasks management và sáng ở cả danh sách lẫn chi tiết; giao diện tối, sáng, khổ 375px; console không lỗi.
- Thao tác ghi trên Mongo staging (người dùng duyệt), làm trên You-ra local với issue `bf1c671143f11395e96c8e9666bea515`:
  - "Đã xử lý" → `status = resolved`, `resolved_by = "Hùng Sói"`; "Mở lại" → trả về `unresolved`, `resolved_*` về `null` như ban đầu.
  - "Nhờ bot xem lại" → `bot.state = requested`, `bot.requested_by = "Hùng Sói"`; bot thật nhận ngay và đánh dấu lại "Bot bỏ qua" (lỗi tải file JS/CSS).
- Cron `classify_errors` chạy ở local (Mongo staging, AntiYouPass, Lark trỏ về server giả): 3 nhóm lỗi backend thật → 3 pattern mới (`booking_build_order_invalid_request` error 70%, `writing_ai_check_answer_valid_failed` error 75%, `onboarding_ai_analysis_retries_exhausted` error 90%), không có critical nên không gửi Lark. Trên You-ra local hiển thị đúng `pattern_type`, level, độ tin cậy, nhãn "AI chưa chắc" (dưới 80%), mô tả, lý do, hàm gây lỗi, tags, chuỗi hàm gọi, "Báo Lark: Chưa gửi".
- Replay: chưa phát được ở local vì key DigitalOcean trong `.env` local của app-api không hợp lệ (bucket trả `InvalidAccessKeyId`), không phải do code You-ra. Cần kiểm trên staging, kèm CORS của bucket `youpass-space-staging` có cho domain You-ra hay không.

## Review

2 nhóm (bảo mật, logic + chất lượng-quy ước), phát hiện đã kiểm với code:

- you-ra-api (bảo mật + logic + quy ước), đã sửa: client app-api tách sang `src/integrations/app-api/` theo `docs/architecture.md`; lỗi app-api không trả nguyên cho trình duyệt (401/403/5xx → 502, 4xx chỉ giữ `message`, `error_code`), log khi app-api lỗi; kiểm định dạng id để không đi được path khác của app-api; DTO cho query; tên rỗng thì dùng email; không đi theo redirect để secret không sang host khác; lỗi thiếu cấu hình không lộ tên env; chặn tài khoản "Internal Service" của You-ra.
- FE và app-api, đã sửa: event đang xem nhảy khi đổi trang danh sách event → ghi event mặc định vào URL như CRM; comment chép từ CRM trong `format.ts`, `types.ts`; câu báo riêng khi user You-ra chưa ACTIVE (403); app-api nhánh secret từ chối PATCH/POST khi thiếu `X-Error-Actor`, log `auth.error_tracking.ok`.
- Giữ theo quyết định của người dùng: mọi thành viên You-ra ACTIVE đều xem và thao tác; dùng chung `INTERNAL_SERVICE_SECRET`; người thao tác lưu bằng tên You-ra.
- Giữ như CRM: đổi trạng thái hoặc nhờ bot tải lại event đang xem nên replay phát lại từ đầu.

## Ngoài phạm vi

- you-ra-api `GET /users` trả nguyên model `User`, gồm `permanent_token` (token 100 năm dùng cho MCP) của mọi user (`src/modules/users/repositories/users.repository.ts` `findAll`, không có serializer lọc).
- you-ra-api: JWT secret mặc định `dev-secret-change-me` khi thiếu `JWT_SECRET`; `jwt.strategy` không kiểm `status` user; `PATCH /users/:id/sync-lark` không có AdminGuard.
