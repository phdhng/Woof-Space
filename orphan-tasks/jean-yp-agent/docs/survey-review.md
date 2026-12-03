# Khảo sát gộp yp-agent vào J.E.A.N — mảng review code

Nguồn yp-agent đọc ở `origin/main` (`c34e61f`, 2026-11-30) của `Backend/yp-agent`. Nguồn J.E.A.N đọc trực tiếp ở
`Woof-space/.agents`. Viết tắt: **YP** = yp-agent, **JN** = J.E.A.N.

## 1. Đối chiếu thành phần

| # | Thành phần YP | Thành phần JN tương ứng | Đề xuất | Ghi chú |
|---|---|---|---|---|
| 1 | `skills/reviewing-pr/SKILL.md` — chế độ `pr` | `skills/reviewing-pr/SKILL.md` | Gộp vào JN `reviewing-pr` | YP có mà JN thiếu: nhiều PR của 1 task + Step 7b cross-PR (nhóm `integration`), bước verify bằng agent riêng (Step 6), thang 4 mức + sàn "vi phạm quy ước đã ghi ≥ 🟠", mẫu report và mục "Writing" (PO đọc được, ≤ 40 từ/finding), style review (Before starting 6), Codex second opinion (4b), quy tắc chunk ≤ 800 dòng/≤ 25 file và giữ các lớp của 1 tính năng chung chunk. JN có mà YP không có (giữ): không checkout/tạo nhánh/worktree, đọc code bằng `git show <head_sha>`; diff theo `baseRefOid`/`headRefOid`; bản nháp comment ở scratchpad + đồng ý lần 2 mới đăng; gọi `capturing-memory`; Handoff sang `create-task` |
| 2 | `skills/reviewing-pr/SKILL.md` — chế độ `self` | `running-task` bước 5 + `go-backend` (Handoff review) | Cần hỏi (M5, M6) | YP: tác giả chỉ điều phối, review bằng sub-agent mới, không tự sửa; findings trả về bước code; lượt re-check do verifier chấm `fixed in <sha>`; report có `**Status**: open/resolved`; phải commit/stash trước khi review. JN: đã dùng agent mới cho review, nhưng luồng chính tự kiểm phát hiện rồi tự sửa; review cả phần chưa commit; không có report file, kết quả ghi doc task |
| 3 | `skills/reviewing-pr/security-rules.md` | `skills/reviewing-pr/security-rules.md` (bản chép, gốc `a595122`) | Giữ bản JN, đồng bộ theo `rule-sources.md` §5 | YP không đổi file này và `08-logging.md` từ `a595122` tới nay. JN đã chỉnh: tiêu đề/đối tượng, DEP-1, LOG-1..5 (chép rule H vào), PROC-1 (không ghi vào PR), PROC-2 (không tự thêm test), ghi chú DEP/PROC không báo thành finding |
| 4 | `agents/pr-dimension-reviewer-agent.md` | `agents/dimension-reviewer.md` | Gộp vào JN `dimension-reviewer` | YP có mà JN thiếu: nhóm `convention` (đi từng `CONV-n`, dòng `Checked:`, so "Mẫu chuẩn", "code chép từ nhánh chưa lên main không phải tiền lệ"), nhóm `integration`; tiêu chí từng nhóm dài hơn (logic: đổi hành vi với client cũ; bảo mật: SSRF, webhook, upload, rate limit, gọi AI tốn tiền...; dữ liệu: migration chạy lại, job chạy 2 lần/nhiều pod, timeout/retry); output có trường cố định (`severity/group/rule/location/trigger/evidence/fix/question/pre-existing`); "không có finding thì nói đã kiểm gì"; hỗ trợ `gitread`. JN có mà YP không: chế độ local (working tree, file chưa track), đọc bằng `git show <head_sha>` không cần worktree |
| 5 | `agents/review-finding-verifier-agent.md` | Không có (luồng chính tự kiểm ở `reviewing-pr` bước 4, `running-task` bước 5) | Thêm mới (cần hỏi Q1) | Verdict `confirmed/rejected/question/pre-existing`, sửa vị trí, chấm lại mức theo người kích hoạt được, viết lại mô tả, "Noticed, not verified" thay vì thêm finding. Dùng cả cho re-check self mode |
| 6 | `agents/code-reviewer-agent.md` | `agents/code-reviewer.md` | Gộp có chọn lọc (cần hỏi M7) | YP: review nhanh theo yêu cầu, gồm đúng/bảo mật, bám plan, quy ước app, test bị nới, comment (F), logging (H); output theo mẫu `reviewing-pr`. JN: chỉ chất lượng (tái sử dụng, đơn giản hoá, hiệu năng, đúng lớp), được dùng làm nhóm "chất lượng-quy ước" trong mọi lượt review. YP không dùng agent này trong `reviewing-pr` |
| 7 | `contexts/<repo>/app-{structure,conventions,code-review,security}.md` | `rule-sources.md` §2 (chọn bản mới hơn giữa `app-context/` của repo và `contexts/<repo>/` trên `origin/main` YP) | Giữ cách JN đang làm; bổ sung cách dùng `CONV-n`, "Mẫu chuẩn" (cần hỏi M2) | Hiện `contexts/app-api/app-code-review.md` của YP (2026-11-29) có 20 mã `CONV-n`; `app-api/app-context/app-code-review.md` của repo (2026-11-03) không có mã nào → JN sẽ chọn bản YP, nhưng không agent nào của JN được dặn đi từng mã |
| 8 | `app-context/app-code-review.md` (template, mục 5 "CONV") | Không có | Cần hỏi (M2) | Chỉ cần nếu JN tự viết/bổ sung quy ước có mã |
| 9 | `rule D` (`rules/04-document-boundaries.md`) | `rule-sources.md` §2 | Gộp phần chọn bản mới hơn (JN đã có); bỏ phần `hub_rules.py` sinh bản copy ở gốc hub | YP: ở hub thì đọc bản copy do `hub_rules.py` sinh, không ở hub thì tự so ngày. JN chỉ có trường hợp tự so ngày |
| 10 | `contexts/review-styles/README.md` + 10 file người + `fe.md` | `rule-sources.md` §3 (dùng `fe.md` cho repo FE; style người khác khi được gọi tên) | Giữ cách JN đọc thẳng từ YP, không chép (cần hỏi Q3) | `hung.md` là style của chính người dùng (GitHub `phdhng`, 54 comment FE): code thừa, xoá nhầm code đang dùng, dữ liệu rỗng, dùng thứ có sẵn, HTML đúng nghĩa, gọn. JN chưa dùng file này |
| 11 | `rules/scoped/06-code-comments.md` (F) | `rule-sources.md` §3 (truyền cho `code-reviewer` khi có YP); `rules/code-style.md` | Cần hỏi (M1) | Mâu thuẫn trực tiếp với quy ước comment của JN |
| 12 | `rules/scoped/08-logging.md` (H) | `security-rules.md` LOG-1..5 + `go-backend` mục Log | Không cần chép thêm — đã có ở LOG-1..5 | `go-backend` mục Log ngắn hơn H (không có tên sự kiện `<domain>.<flow>.<outcome>`, mức log, field cho AI/thanh toán) — chỉ ảnh hưởng lúc code, không ảnh hưởng review vì nhóm logging đã nhận LOG/H |
| 13 | `rules/09-git-workflow.md` (I) — "trước khi mở PR phải có self-review resolved" | `running-task`, memory `feedback.md` | Cần hỏi (M5) | |
| 14 | `hooks/scripts/guard_bash.py` — `gh pr create` đòi report `**Status**: resolved` | Không có hook nào trong JN; `Woof-space/.claude/` không có `settings.json` | Không cần (cần hỏi Q4) | Hook tìm report theo cấu trúc hub (`find_hub` cần `.agent/` + `repos/`) → không chạy được ở Woof-space |
| 15 | `hooks/scripts/check_comments.py` — chặn comment tiếng Việt (PostToolUse) | Không có | Cần hỏi (M1, Q4) | Phụ thuộc kết quả M1 |
| 16 | `shared/codex-handoff.md` + Step 4b | Không có | Cần hỏi (Q2) | |
| 17 | `docs/review-style-*.md`, `docs/upgrade-2026-11/01-review-code.md`, `decisions.md` (R1–R4) | Không có | Không cần chép — chỉ là bối cảnh; trích kết luận vào mục 2 | R1: giữ review 1 lượt cho diff nhỏ + sàn 🟠; R2: self-review ở session mới; R3: quy ước 3 loại (lint/mẫu/phán đoán `CONV-n`); R4: hook chỉ kiểm `Status: resolved` |
| 18 | `agents/README.md`, `README.md` (luồng `running-task` 8 bước, plugin prefix) | `agents/README.md`, `skills/README.md` (bản đồ luồng, Handoff) | Cập nhật bảng/bản đồ luồng JN khi thêm verifier | |

## 2. Khác biệt quy trình — vì sao JN ra ít phát hiện hơn

Lưu ý khi đối chiếu: theo file hiện có, JN **đã** truyền `contexts/<repo>/app-*.md`, rule H (cho nhóm logging) và rule F
(cho `code-reviewer`) vào agent (`rule-sources.md` §2–3). Khoảng hở nằm ở cách agent dùng các nguồn đó.

| Khía cạnh | YP | JN | Tác động lên số phát hiện |
|---|---|---|---|
| Phạm vi diff | Self: `origin/<base>...HEAD` cả nhánh. PR: merge base | `running-task`: chỉ file trong mục "Thay đổi" của plan; sửa xong chỉ review lại file vừa sửa với nhóm liên quan | JN có thể bỏ sót file nằm ngoài plan nhưng có trong diff |
| Chunk | ≤ 800 dòng, ≤ 25 file/chunk; giữ route+handler+service+repo+migration 1 tính năng chung 1 chunk | "Theo khối liên quan", không có ngưỡng | Ít khác biệt |
| Nhóm tiêu chí | 5 nhóm cùng 1 agent: logic, security, data-performance, logging, **convention** (+ integration) | 4 nhóm ở `dimension-reviewer` (loại trừ style/đặt tên/đơn giản hoá); quy ước giao `code-reviewer` (vai trò: tái sử dụng, đơn giản hoá, hiệu năng, đúng lớp) | **Nguyên nhân chính**: không agent nào của JN có nhiệm vụ "nhóm convention" theo nghĩa của YP |
| Cách chấm quy ước | Đi **từng mã** `CONV-n`, bỏ qua mã không áp dụng, trả `Checked: CONV-1 ✓, CONV-2 ✗ (#n)...`; mở "Mẫu chuẩn" so từng lớp; F cho comment | `code-reviewer` đọc nguồn quy tắc rồi "đối chiếu"; "không báo style/format nếu repo không có convention rõ ràng" | YP đo trên PR #3054: lỗi quy ước đã ghi vẫn sót 1–2/6 mỗi lượt và sót ngẫu nhiên → lý do đi từng mã (`01-review-code.md` §1.4, R3) |
| Mức độ | 4 mức 🔴/🟠/❓/🟢; **sàn**: vi phạm quy ước đã ghi ≥ 🟠; mức theo hậu quả, không theo nhóm | 3 mức nặng/trung bình/nhẹ + câu hỏi; P2 → nhẹ; không có sàn | YP đo: review 1 lượt xếp mọi lỗi quy ước vào 🟢 → người đọc bỏ qua (`01-review-code.md` §1.4, R1) |
| Kiểm lại | Agent verifier **mới**, verdict cố định, chấm lại mức, sửa vị trí; không thêm finding | Luồng chính tự đọc `file:dòng` và kết luận | Không chứng minh được ảnh hưởng tới số phát hiện; khác ở độ độc lập và mức được chấm lại |
| Self mode | Session viết code không review, không tự đánh dấu đã sửa; re-check bằng verifier; chạy lại nhóm có 🔴/🟠 trên file đổi | Agent mới review, luồng chính kiểm và sửa luôn | YP ghi lý do: tác giả tự chấm thì dễ dãi (13/13 report epic 015 ghi `resolved`, owner vẫn tìm ra 14 lỗi) |
| Report | File report riêng mỗi lượt, mẫu cố định, tiếng Việt cho PO, đánh số 1..N, "Có từ trước" chỉ mức 🔴/🟠, "Chưa kiểm" | PR: mẫu riêng có "Mục tiêu PR", "Kết luận", nhãn nhóm. Local: không có file report, ghi doc task | |
| Nguồn quy tắc | `security-rules.md`, `contexts/<repo>/` (rule D), F, H, I; style review | Giống (qua `rule-sources.md`), trừ I và style người | |
| Style review | FE mặc định `fe.md`; gọi tên người thì thêm "Soi gì" của người đó | Chỉ `fe.md` | |

## 3. Phụ thuộc hạ tầng hub và tương ứng ở Woof-space

| Thứ YP dùng | YP | Tương ứng Woof-space / JN | Đề xuất |
|---|---|---|---|
| Gốc làm việc | Hub có `.agent/` (submodule YP) + `repos/` bare clone; `find_hub` dựa vào 2 thư mục này | Woof-space + `.agents/` (clone JN); repo app ở `Backend/<repo>`, `Frontend/<repo>`, symlink qua `epics|orphan-tasks/<slug>/repos/` | Mọi đường dẫn `<hub>/...` viết lại theo Woof-space |
| Report review PR | `<ws>/reviews/<repo>-pr<n>.md` với `<ws>` = `epics/<slug>` hay `tasks/<slug>`; PR lẻ: `<hub>/reviews/`; PR của task chưa có workspace: `<hub>/tasks/review-<id>/` | JN: `<workspace>/reviews/<repo>-pr<n>.md` (đang có `Woof-space/reviews/app-api-pr2987.md`) | Cần hỏi (M8) |
| Report self-review | `<ws>/reviews/<repo>-<branch>.md` (hook đọc đúng tên này) | Doc task (`docs/` của epic/orphan-task) | Cần hỏi (M5) |
| Worktree review | `git worktree add <hub>/reviews/worktrees/<repo>-pr<n> review/pr-<n>` | JN cấm; đọc bằng `git show <sha>` | Giữ cách JN (M7) |
| Workspace | `epics/<slug>/apps/` worktree, `tasks/<slug>/docs/task.md` | `epics/<slug>/{docs,repos}`, `orphan-tasks/<slug>/{docs,repos}` | Map `tasks/` → `orphan-tasks/`, `apps/` → `repos/` symlink |
| `gitread` / bot mode (`YP_AGENT_MODE=bot`) | Bot `yp-task-bot` chỉ được đọc git qua `gitread` | Không có bot | Không cần |
| Plugin prefix | `yp-agent:<skill>`, `yp-agent:<agent>` | Không prefix, symlink `.claude/{skills,agents,commands}` | Bỏ prefix khi chép |
| Rule scoped (`paths:`) | F, H chỉ nạp khi đọc file trong `apps/`, `repos/`, `reviews/worktrees/`; copy vào `<hub>/.claude/rules/yp-agent/` bằng `hub_rules.py` | JN nạp rule qua `@import` ở `CLAUDE.md`, không có `paths:` | Nếu giữ F/H dạng rule: đặt vào file nguồn quy tắc review thay vì rule luôn nạp |
| Codex | `codex exec -C <worktree> -s read-only` + `shared/codex-handoff.md`; AGENTS.md cho Codex | Không có | Q2 |
| Hook | `hooks/hooks.json` qua plugin (`${CLAUDE_PLUGIN_ROOT}`); Codex qua `<hub>/.codex/hooks.json` | JN không có hook, Woof-space không có `.claude/settings.json` | Q4 |
| You-ra | `managing-youra-tasks` (REST) lấy task + doc cho review | MCP `you-ra` | Dùng MCP You-ra |
| `docs/comprehensive_code_review_guidelines_v3.md` của app | Đọc phần liên quan | JN đã có (`rule-sources.md` §2) | Giữ |

## 4. Mâu thuẫn cần chốt

**M1 — Comment trong code**
- YP: F (`rules/scoped/06-code-comments.md`): comment chỉ cho điều code không tự nói (ràng buộc ẩn, workaround...), tiếng Anh;
  hook `check_comments.py` chặn comment tiếng Việt; `CONV-20` (🟢) của app-api.
- JN: `rules/code-style.md`: "Code mới viết không kèm comment (kể cả comment giải thích why, docstring)... Chỉ thêm comment khi
  người dùng yêu cầu. Sửa file có sẵn thì giữ nguyên comment đang có."
- Ảnh hưởng: review theo F sẽ chấp nhận comment "why" mà JN không cho viết; review theo JN sẽ báo mọi comment mới, kể cả comment F cho phép trong PR người khác.
- Lựa chọn: (a) Code của mình theo JN, review PR người khác theo F; (b) theo F ở mọi nơi (sửa `code-style.md`); (c) theo JN ở mọi nơi (bỏ F khỏi nguồn quy tắc).

**M2 — Nơi đặt và cách dùng quy ước app**
- YP: rule D — context nằm trong `contexts/<repo>/` của YP, sửa qua PR YP; quy ước cần phán đoán thành `CONV-n` (tối đa 30); template `app-context/app-code-review.md`.
- JN: `rule-sources.md` §2 chọn bản mới hơn giữa `app-context/` của repo và YP; memory feedback "Đọc tài liệu kiến trúc/quy ước của repo..." nêu `app-context/` làm ví dụ.
- Ảnh hưởng: khi người dùng muốn ghi thêm quy ước (qua `incorporating-feedback`), JN không biết ghi vào đâu; agent JN không được dặn đi từng `CONV-n`.
- Lựa chọn: (a) chỉ đọc, JN không ghi quy ước app; quy ước mới đề xuất qua PR YP; (b) ghi vào `app-context/` của repo; (c) ghi vào `contexts/<repo>/` YP rồi tự mở PR (cần người dùng đồng ý từng lần).

**M3 — Ngôn ngữ và văn phong report**
- YP: report, chat, comment GitHub đều tiếng Việt cho PO đọc; 1 finding = hậu quả → cách sửa → `file:dòng`, ≤ 40 từ, không nhãn trường, không tên hàm trong câu vấn đề; không "Điểm tốt", không tóm tắt PR.
- JN: mẫu report có "Mục tiêu PR", nhãn mức và nhóm trên tiêu đề, "Kết luận"; viết vấn đề → tình huống → hướng sửa.
- Ảnh hưởng: 2 kiểu report trong cùng workspace; comment đăng lên GitHub khác giọng team.
- Lựa chọn: (a) theo mẫu YP hoàn toàn; (b) mẫu YP cho comment GitHub, mẫu JN cho report nội bộ; (c) giữ JN.

**M4 — Thang mức độ**
- YP: 🔴/🟠/❓/🟢, sàn "vi phạm quy ước đã ghi ≥ 🟠", P0/P1/P2 → 🔴/🟠/🟢 (`SKILL.md` Severity).
- JN: nặng/trung bình/nhẹ + câu hỏi, P0 → nặng, P1 → trung bình, P2 → nhẹ (`rule-sources.md` §2).
- Lựa chọn: (a) dùng thang YP + sàn; (b) giữ tên mức JN nhưng thêm sàn; (c) giữ nguyên JN.

**M5 — Self-review trước PR, `Status: resolved`, hook `gh pr create`**
- YP: rule I + `running-task` bước 4: phải có report self-review `**Status**: resolved` trước khi mở PR; hook hỏi lại nếu thiếu; self mode yêu cầu "commit or stash work in progress first"; `opening-pr` chép tóm tắt self-review vào mô tả PR.
- JN: memory "Không đề xuất commit/push — người dùng tự làm", "Mô tả PR chỉ tóm tắt thay đổi"; `running-task` cấm commit, push, tạo PR; review cả phần chưa commit.
- Ảnh hưởng: self mode YP cần commit để có SHA cho `fixed in <sha>`; tóm tắt self-review vào PR ngược memory.
- Lựa chọn: (a) giữ review local của JN (cả phần chưa commit), thêm report file có `Status` nhưng không hook, không chép vào PR; (b) theo YP đầy đủ khi làm repo team (người dùng commit trước khi review); (c) bỏ hẳn khái niệm `Status`.

**M6 — Ai sửa phát hiện khi tự review**
- YP: self mode "does not fix"; người sửa không tự đánh dấu đã sửa; re-check bằng verifier mới; 🟠 bỏ qua phải có owner đồng ý.
- JN: `running-task` bước 5: luồng chính kiểm rồi sửa luôn phát hiện xác nhận trong phạm vi, review lại file đã sửa.
- Lựa chọn: (a) theo YP (sửa → verifier re-check); (b) giữ JN, chỉ thêm verifier ở bước kiểm; (c) giữ nguyên JN.

**M7 — Checkout PR và worktree**
- YP: Step 2 tạo nhánh `review/pr-<n>` + worktree `reviews/worktrees/<repo>-pr<n>`.
- JN: `reviewing-pr` cấm checkout/tạo nhánh/worktree; memory "không tự tạo nhánh mới, git worktree hay thư mục checkout mới".
- Lựa chọn: (a) giữ `git show <sha>` (agent không cần worktree); (b) cho tạo worktree tạm trong scratchpad, xoá sau review.

**M8 — Nơi ghi report review PR**
- YP: theo workspace của task/epic (`<ws>/reviews/`), tạo `tasks/review-<id>/` cho PR của task chưa có workspace; chỉ PR lẻ mới ở `<hub>/reviews/`.
- JN: luôn `<workspace>/reviews/` ở gốc Woof-space.
- Lựa chọn: (a) PR thuộc epic/orphan-task đã có thì ghi `<slug>/docs/` hoặc `<slug>/reviews/`, còn lại `Woof-space/reviews/`; (b) giữ JN.

**M9 — Test trong review**
- YP: `code-reviewer-agent` mục 4 báo "behavior mới không có test khi app có test suite"; app-api `CONV-18`; PROC-2 gốc "có test cho trường hợp tấn công".
- JN: memory "Không tự thêm file test tự động vào source code"; JN đã sửa PROC-2 thành kiểm bằng gọi API thật.
- Ảnh hưởng: review PR người khác có thể báo thiếu test; tự review thì finding đó đẩy assistant viết test.
- Lựa chọn: (a) PR người khác theo YP, tự review bỏ check này; (b) bỏ ở mọi nơi; (c) theo YP mọi nơi.

**M10 — Ngôn ngữ rule/skill/agent**
- YP: rule viết tiếng Anh để tiết kiệm token (`rules/README.md`); skill/agent tiếng Anh.
- JN: toàn bộ tiếng Việt.
- Lựa chọn: (a) viết lại tiếng Việt khi gộp; (b) giữ nguyên tiếng Anh phần chép từ YP (dễ đồng bộ diff sau này).

## 5. Câu hỏi khác

- **Q1** — Thêm agent verifier riêng (thay luồng chính tự kiểm) cho cả review PR và tự review? Tốn thêm 1 lượt agent mỗi ~10 phát hiện.
- **Q2** — Có cần Codex second opinion (Step 4b) không? Máy có cài `codex` không?
- **Q3** — Có muốn dùng `review-styles/hung.md` (style của chính bạn) làm mặc định khi review, ít nhất với repo FE? Style người khác giữ "chỉ khi gọi tên"?
- **Q4** — JN có muốn có hook không (chặn comment tiếng Việt, kiểm report trước `gh pr create`)? JN hiện không có cơ chế hook trong `install.sh`.
- **Q5** — Đăng comment GitHub theo cách YP (1 review `COMMENT`, comment theo dòng, đánh `#n`, "Nhỏ:" cho 🟢) hay giữ cách JN (nháp ở scratchpad, đồng ý 2 lần, có thể 1 comment chung)? Có thể gộp: định dạng YP + quy trình duyệt JN.
- **Q6** — Có cần review nhiều PR của 1 task + kiểm chéo (Step 7b, nhóm `integration`) không?
- **Q7** — `code-reviewer` của JN đổi thành gì: (a) giữ vai trò chất lượng, thêm nhóm `convention` vào `dimension-reviewer`; (b) mở rộng thành bản YP (review nhanh theo yêu cầu)?
- **Q8** — "Có từ trước": chỉ liệt kê mức 🔴/🟠 như YP, hay giữ liệt kê hết như JN?
- **Q9** — Skill đồng bộ YP sau này: theo dõi những file nào của mảng review (đề xuất: `skills/reviewing-pr/*`, 2 agent review, `rules/scoped/06|08`, `contexts/review-styles/README.md`)?

## 6. Cấu trúc file JN sau khi gộp mảng này (đề xuất)

- Sửa `skills/reviewing-pr/SKILL.md` — thêm self mode (theo M5/M6), nhiều PR + cross-PR (Q6), thang mức + sàn (M4), mẫu report + "Writing" (M3), style (Q3), verify bằng agent (Q1).
- Sửa `skills/reviewing-pr/rule-sources.md` — nhóm `convention` + cách dùng `CONV-n`/"Mẫu chuẩn", F theo M1, review style, mục đồng bộ YP mở rộng.
- Giữ `skills/reviewing-pr/security-rules.md` — cập nhật dòng "Gốc" khi đồng bộ.
- Thêm `skills/reviewing-pr/report-template.md` (nếu SKILL.md quá dài) — mẫu report + quy tắc viết.
- Sửa `agents/dimension-reviewer.md` — thêm nhóm `convention`, `integration`, tiêu chí chi tiết, output có trường cố định, dòng `Checked:`.
- Thêm `agents/review-finding-verifier.md` — theo Q1.
- Sửa `agents/code-reviewer.md` — theo Q7.
- Sửa `skills/running-task/SKILL.md` bước 5 — theo M5/M6, gọi `reviewing-pr` self mode hoặc giữ luồng hiện tại + verifier.
- Sửa `skills/go-backend/SKILL.md` Handoff — trỏ cùng luồng tự review.
- Sửa `rules/code-style.md` — chỉ khi M1 chọn (b).
- Sửa `skills/README.md` (bản đồ luồng) và `agents/README.md` (bảng agent).
- Thêm (tuỳ Q4) cấu hình hook + script trong JN và bước nối trong `install.sh`.

## 7. Quyết định

| # | Chốt |
|---|---|
| M1 | Code tự viết theo `rules/code-style.md` của JN (không comment mới); review PR người khác chấm theo F |
| M2 | Chép `contexts/` của yp-agent vào JN tại `contexts/youpass/`, skill đồng bộ giữ khớp; quy ước mới ghi vào bản JN |
| M3 | Văn phong report theo yp-agent hoàn toàn |
| M4 | Thang 🔴/🟠/❓/🟢 kèm sàn "vi phạm quy ước đã ghi ≥ 🟠" |
| M5 | Tự review gồm cả phần chưa commit, có file report kèm `Status`; không hook, không chép report vào mô tả PR |
| M6 | Luồng chính sửa phát hiện như JN, thêm agent kiểm riêng |
| M7 | Review PR bằng `git show <sha>`, không tạo nhánh/worktree |
| M8 | PR thuộc epic/task đã có thư mục → ghi report vào thư mục đó; còn lại `Woof-space/reviews/` |
| M9 | Báo "thiếu test" khi review PR người khác; tự review thì bỏ |
| M10 | Viết lại tiếng Việt |
| Q1 | Thêm agent kiểm lại từng phát hiện, dùng cho cả review PR và tự review |
| Q2 | Không dùng Codex |
| Q4 | Hook để lại, quyết ở mảng Rule nền và hook |
| Q5 | Định dạng comment GitHub của yp-agent (1 review, comment theo dòng, `#n`) + người dùng duyệt trước khi đăng |
| Q6 | Có review nhiều PR của 1 task kèm kiểm chéo |
| Q7 | `code-reviewer` chấm chất lượng; nhóm quy ước giao `dimension-reviewer`, đi từng `CONV-n` |
| Q8 | Mục "lỗi có từ trước" chỉ liệt kê 🔴/🟠 |
| Q3 | `review-styles/` chứa style theo repo hoặc theo lĩnh vực FE/BE (mặc định) và 1 file cá nhân `hung.md` (dùng khi gọi tên). yp-agent có `fe.md`, chưa có style BE hay theo repo |
| Q9 | Skill chung `syncing-other-agents`, mỗi nguồn 1 thư mục con (đầu tiên `yp-agent/`) ghi danh sách file theo dõi và mốc commit đồng bộ lần trước. Mảng review theo dõi `skills/reviewing-pr/*`, 2 agent review, rule F, H, `contexts/` |
| Thêm 1 | `rules/core.md`: thư mục việc có thêm `reviews/` (tạo khi có report review đầu tiên) |
| Thêm 2 | Tự review task nhiều repo có bước kiểm chéo nhóm `tích hợp` (yp-agent chỉ có ở chế độ `pr`) |
| Thêm 3 | `rules/core.md` mục "Xác minh trước khi báo xong" trỏ sang `reviewing-pr` chế độ tự review |
| Thêm 4 | Đường nhẹ cho tự review: diff ≤ ~150 dòng, ≤ 5 file, không đụng phần nhạy cảm → 1 lần `dimension-reviewer` nhóm `gộp` (logic + bảo mật + quy ước, vẫn đi từng `CONV-n`, vẫn áp sàn), bỏ `code-reviewer`; chế độ `pr` luôn đủ bộ |
