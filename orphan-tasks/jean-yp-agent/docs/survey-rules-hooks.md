# Khảo sát gộp yp-agent vào J.E.A.N — mảng rules nền + hooks

Nguồn yp-agent đọc ở `origin/main` (`c34e61f`) của `Backend/yp-agent`; nguồn không có commit mới từ mốc đồng bộ. Nguồn
J.E.A.N đọc ở working tree `Woof-space/.agents`. Viết tắt: **YP** = yp-agent, **JN** = J.E.A.N. Quyết định §7 của
`survey-review.md`, `survey-task-pr.md`, `survey-epic-docs.md` coi là đã chốt.

## 1. Rules nền

| # | Rule YP | Nội dung | JN đã có | Quyết định |
|---|---|---|---|---|
| R1 | `01-anti-hallucination.md` A | Không khẳng định về code chưa đọc đúng dòng; doc trích code ghi `file:line` | Không | Lấy vào `rules/core.md` |
| — | A | Không tự điền quy tắc nghiệp vụ; nhiều phương án thì hỏi | `core.md` "Luôn hỏi lại khi chưa rõ", `writing-epic-docs` mục Câu hỏi mở | Bỏ |
| — | `02-workflow-discipline.md` B | Plan chỉ viết khi đã có `requirement.md`, `research.md` | Không, JN không dùng chuỗi doc này | Bỏ |
| R2 | B | Người dùng sửa 1 quyết định thì cập nhật mọi chỗ phụ thuộc | 1 phần ở Gotchas `running-epic` | Lấy vào `rules/core.md` |
| — | B | Ghi tiến độ bằng `logging-progress` / `task.md` | Tiến độ và Nhật ký của doc task | Bỏ |
| R3 | `03-operational-safety.md` C | Force-push, xoá nhánh cần người dùng đồng ý từng lần; không sửa migration đã chạy production | Có force-push; thiếu xoá nhánh, migration | Lấy vào `rules/git-workflow.md`, `agents/migration-writer.md` |
| — | C | Chỉ sửa trong app task nêu | Gotchas `running-task` | Bỏ |
| — | C | Ghi DB chỉ local và staging theo test plan; không in credential | "Không được" của `testing-api` | Bỏ (hook H2 chặn bằng máy) |
| — | `04-document-boundaries.md` D | Tách requirement/plan theo file; `contexts/<repo>/` qua `hub_rules.py`; doc tiếng Việt | `rule-sources.md` §2; JN viết tiếng Việt | Bỏ |
| R4 | `07-audience-awareness.md` G | Viết theo người đọc: dev dùng `file:line`, QC/PO tả hành vi nhìn thấy | "Viết cho người đọc" chưa có phần người đọc | Lấy, mục 10 "Viết cho người đọc" của `rules/core.md` |
| — | `README.md`, `core.md`, `00-header.md` | Rule viết tiếng Anh cho đỡ token; nối hub bằng `hub_rules.py` | Ngược quyết định "Rule, skill, agent viết tiếng Việt" | Bỏ |

## 2. Hooks

JN chưa có hook nào. Phiên làm việc thường chạy ở chế độ bypass permissions, nên rule chỉ là lời dặn; hook là lớp chặn
bằng máy duy nhất.

| # | Hook YP | Làm gì | Quyết định |
|---|---|---|---|
| H1 | `guard_migration.py` | Chặn sửa file migration đã có trên `main`/`master` | Lấy nguyên ý, viết lại thành `hooks/guard_migration.py` |
| H2 | `guard_bash.py` | Git: force-push, push/commit lên nhánh môi trường và nhánh chính, tên nhánh, report tự review trước `gh pr create`. DB: ghi production/remote, schema và ghi hàng loạt trên staging. Chế độ bot, file token You-ra | Lấy phần git (bỏ kiểm tên nhánh, kiểm report) cộng xoá nhánh, và phần DB; bỏ chế độ bot, file token. Viết thành `hooks/guard_bash.py` |
| — | `check_comments.py` | Bắt comment tiếng Việt, đòi viết lại tiếng Anh | Bỏ: JN không viết comment mới, hook lại thấy cả comment cũ trong đoạn sửa nên báo nhầm |
| — | `session_state.py` | Nhắc bước tiếp theo khi mở/compact phiên từ `tasks/*/task.md` và cờ `status:` | Bỏ: JN không dùng cấu trúc đó. Viết lại để đọc "Tiến độ" của doc task: để sau |
| — | `yp_hooklib.py` | Hàm chung: ra quyết định, đọc file sửa, Codex, bot | Lấy phần ra quyết định và đọc file sửa thành `hooks/hooklib.py`; hằng số ở `hooks/const.py` |

## 3. Cách cài

- `install.sh` ghi `hooks.PreToolUse` vào `.claude/settings.json` của project: `Bash` → `guard_bash.py`,
  `Edit|Write|MultiEdit` → `guard_migration.py`, lệnh `python3 -B "$CLAUDE_PROJECT_DIR/.agents/hooks/<file>"`.
- Giữ nguyên cài đặt khác của file; mục cũ trỏ vào `.agents/hooks/` bị thay, chạy lại không tạo trùng.
- Project đã cài J.E.A.N từ trước chạy lại `install.sh` 1 lần; sau đó chỉ chạy lại khi danh sách hook đổi.

## 4. Quyết định của người dùng

| # | Chốt |
|---|---|
| R1–R4 | Lấy 4 rule nền theo §1 |
| H1, H2 | Lấy 2 hook theo §2, cài qua `install.sh` |
| Bỏ | `check_comments`, `session_state`, chế độ bot, kiểm tên nhánh, kiểm report trước `gh pr create`, rule tiếng Anh |
| `sources.md` | Theo dõi thêm các rule và hook đã lấy; "Quyết định giữ" ghi danh sách hook đã chọn và phần không lấy |
