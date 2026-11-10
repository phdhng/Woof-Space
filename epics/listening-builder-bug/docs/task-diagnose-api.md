# Task: API chẩn đoán Listening Builder

API chỉ đọc để bot Athena kiểm tra builder của 1 câu hỏi mà không phải chạy script: server đối chiếu sẵn audio của từng practice question với transcript và vùng đáp án `locate_info`, gắn cờ các lỗi phát hiện được bằng luật; phần đánh giá ngữ nghĩa (giải thích đúng/sai, người nói, lộ đáp án) để Athena tự làm.

## Tiến độ

Task: API chẩn đoán Listening Builder (không có mã task) · Repo/nhánh: `app-agents-service` @ `feat/listening-builder-diagnose` (tạo từ `main` @ `22e319c`)

- [x] 1. Xác định task
- [x] 2. Đọc ngữ cảnh
- [x] 3. Plan đã duyệt
- [x] 4. Code — compile + import qua; tách `_answer_zone_bounds` cho kết quả giống hệt 180/180 trường hợp trên DB staging
- [x] 5. Review — 7 phát hiện: sửa 6 (số câu lấy thêm theo feature_code và dùng chung hằng `ANSWER_ZONE_LINES_BEFORE` với prompt, audio thiếu `audio_start` → `AUDIO_INVALID`, lọc option không có key `option`, dùng chung `_locate_indexes`, bỏ trả `question_set` thừa, comment); 1 ngoài phạm vi (cờ audio không trùng dòng nào)
- [x] 6. Test — 7/7 case lỗi + phân quyền đạt; 5/5 câu happy path khớp đối chiếu SQL độc lập
- [x] 7. Chốt

## Plan

**Phạm vi**
- `GET /v1/guided-retry/diagnose?quiz_id=&question_id=`, chỉ đọc — từ task.
- Quyền: mọi role trừ END_USER, dùng `staff_required` có sẵn — từ task.
- Trả dữ kiện đã đối chiếu + cờ máy móc, không tự kết luận "cần sinh lại" — từ task (hướng B).
- Cập nhật `ai-bot-guide.md` và `api.md` để Athena dùng API này thay script — từ task.

**Response**

```json
{
  "data": {
    "question": {"id": 24192, "order": 15, "type": "MAP_DIAGRAM_LABEL", "text": "School",
                 "correct_answers": ["G"], "part_id": 6579, "passage": 2,
                 "question_set": {"id": 859, "title": "Questions 15-20"}},
    "locate": {"paragraph_ranges": [...], "lines": ["L30"]},
    "answer_zone": {"from_line": "L25", "to_line": "L34"},
    "flows": [{
      "flow_id": 590, "feature_code": "listening_map_diagram_label", "created_at": "...",
      "steps": [{
        "sort": 1, "type": "DICTATION",
        "questions": [{
          "practice_question_id": 180880, "sort": 1, "type": "DICTATION",
          "content": "...", "options": [...], "correct_answers": [...], "explanation": [...],
          "audio": [354.875, 357.755],
          "lines": [{"line": "L38", "from": 354.875, "to": 357.755, "speaker": "Speaker 1", "text": "..."}],
          "in_locate": false, "in_answer_zone": false
        }]
      }]
    }],
    "flags": [{"code": "DICTATION_MISSING_LOCATE_LINE", "practice_question_id": null, "detail": "..."}],
    "transcript_window": [{"line": "L22", "from": 241.6, "to": 245.4, "speaker": "Speaker 1", "text": "..."}]
  }
}
```

- Đánh số dòng `L` đúng như prompt sinh builder (dùng lại `QuestionContext.all_vocab_sentences`), để Athena đối chiếu được với `builder_token_log`.
- `lines` của 1 practice question: các câu transcript có khoảng thời gian chồng lên `[audio_start, audio_end]` hơn 0.15 giây.
- `answer_zone`: đúng vùng đáp án builder gửi cho AI (`GuidedRetryAIAgent._build_answer_zone`), áp cho mọi dạng; số câu lấy thêm phía trước theo dạng như lúc sinh (MAP 3, MCQ one 8, còn lại 0). Không có locate_info thì `null`.
- `in_locate` / `in_answer_zone`: câu audio có chồng lên vùng locate / nằm trọn trong vùng đáp án không.
- `transcript_window`: các dòng của vùng đáp án, kèm speaker.
- `flows` là danh sách vì 1 câu có thể bị nhân bản flow.

**Cờ**

| Code | Điều kiện |
|---|---|
| `NO_FLOW` | Câu chưa có practice flow |
| `MULTIPLE_FLOWS` | Có hơn 1 flow |
| `NO_LOCATE_INFO` | `locate_info` thiếu hoặc không đọc được vùng (gồm dạng lồng của `MULTIPLE_CHOICE_MANY`) |
| `AUDIO_INVALID` | Câu `DICTATION` / `INFORMATION` có `audio_end <= audio_start` |
| `DICTATION_MISSING_LOCATE_LINE` | Flow có câu `DICTATION` nhưng không câu nào chồng lên vùng locate |
| `AUDIO_OUTSIDE_ANSWER_ZONE` | 1 câu có audio nằm ngoài vùng đáp án |
| `HIGHLIGHT_NO_KEYWORD_OPTIONS` | Câu `HIGHLIGHT` mà mọi option chỉ là ô trống (`______` / span gap) |
| `CORRECT_ANSWER_NOT_IN_OPTIONS` | Câu có `options` nhưng `correct_answers` không nằm trong các chữ cái option |
| `SPEAKER_LABEL_LEAK` | Nội dung có chuỗi `(Speaker N)` |

Không có cờ cho lỗi ngữ nghĩa (đảo người nói, giải thích MAP sai vị trí, lộ đáp án) — Athena tự đánh giá.

**Thay đổi**
- `app-agents-service/app/controllers/guided_retry_controller.py` — controller — thêm route, validate `quiz_id` / `question_id` là số, map `NotFoundException` → 404, `ValidationError` → 400.
- `app-agents-service/app/services/guided_retry_ai_agent.py` — service — tách phần tính khoảng dòng của `_build_answer_zone` thành hàm trả `(start, end)`, `_build_answer_zone` gọi lại; prompt sinh builder không đổi.
- `app-agents-service/app/services/guided_retry_diagnose_service.py` (mới) — service — tìm Part chứa câu hỏi trong quiz, dựng context bằng `PartService.get_part_detail` + `GuidedRetryService._build_question_context` (cùng cách đánh số dòng với lúc sinh), đọc flow, map audio → dòng, tính cờ.
- `app-agents-service/app/repositories/practice_repository.py` — repository — thêm hàm đọc steps + practice questions của danh sách flow.
- `app-agents-service/app/repositories/guideline_template_repository.py` — repository — thêm hàm lấy `feature_code` theo id (nếu chưa có).
- `Woof-space/epics/listening-builder-bug/docs/ai-bot-guide.md`, `api.md` — docs — thay bước chạy script bằng API.

**Cách test**
- Môi trường: local — chạy `app-agents-service` trên máy (`.env` local đang trỏ DB staging), token lấy bằng login app-api staging theo skill `testing-api`.
- Gọi `GET /v1/guided-retry/diagnose` với vài câu có builder trên staging (gap-filling, matching, map), so kết quả với đối chiếu tay; case lỗi: thiếu tham số, câu không thuộc quiz, quiz không tồn tại, token role END_USER → 403.
- Không thêm file test tự động vào repo.

**Câu hỏi mở**
- Ngưỡng xét audio xa câu chốt? → Không đặt ngưỡng mới; dùng đúng vùng đáp án builder gửi cho AI, áp cho mọi dạng. Ngưỡng chồng thời gian 0.15 giây giữ như cách kiểm trước nay.
- Gọi thẳng `GuidedRetryService._build_question_context`? → Đồng ý, để dùng chung cách đánh số dòng với lúc sinh.
- Redis local? → Mở bằng docker lúc test.

## Kết quả test

Môi trường: local — `PYTHONPATH=. venv/bin/python app/main.py` (cổng 8000, `.env` trỏ DB staging dùng chung, Redis container `redis-db`), token login app-api staging (tài khoản staff role TEACHER, tài khoản học sinh role END_USER). Mọi case chỉ đọc, không ghi DB.

| Case | Request | Kỳ vọng | Thực tế |
|---|---|---|---|
| Thiếu `quiz_id` | `GET /v1/guided-retry/diagnose?question_id=14998` | 400 | 400 — đạt |
| `question_id` không phải số | `?quiz_id=2075&question_id=abc` | 400 | 400 — đạt |
| Câu không thuộc quiz | `?quiz_id=2075&question_id=9169` | 404 | 404 — đạt |
| Quiz không tồn tại | `?quiz_id=999999999&question_id=14998` | 404 | 404 — đạt |
| Không token | `?quiz_id=2075&question_id=14998` | 401 | 401 — đạt |
| Token END_USER | như trên | 403 | 403 — đạt |
| Token TEACHER | như trên | 200 | 200 — đạt |

Happy path, đối chiếu độc lập bằng SQL thô trên DB staging (tự dựng thứ tự câu từ `vocab_linking`, tự đọc `locate_info` và `practice_question.audio_*`), so `locate.lines`, dòng của từng audio và danh sách flow:

| Dạng | quiz / question | Kết quả |
|---|---|---|
| gap-filling | 2168 / 20747 | khớp — cờ `NO_LOCATE_INFO` (locate_info trỏ paragraph 103, ngoài transcript) |
| map | 2075 / 14998 | khớp — `DICTATION_MISSING_LOCATE_LINE`, `AUDIO_OUTSIDE_ANSWER_ZONE` ×2 (dictation L52–L53, vùng L43–L50) |
| matching | 1515 / 9169 | khớp — `MULTIPLE_FLOWS` (149, 531), flow 531 có 4 dictation thiếu audio → `AUDIO_INVALID` |
| mcq many | 2166 / 20748 | khớp — `NO_LOCATE_INFO` (dạng lồng, đúng giới hạn đã biết) |
| mcq one | 1516 / 9205 | khớp — flow 537 có 9 dictation thiếu audio → `AUDIO_INVALID` |

Phần tách `_answer_zone_bounds`: so `_build_answer_zone` trước/sau trên 60 câu staging × 3 mức `lines_before` → giống hệt 180/180.

## Ngoài phạm vi

- Cờ cho audio hợp lệ nhưng không chồng lên dòng transcript nào (vd clip nằm sau cuối transcript) — hiện chỉ thấy qua `lines` rỗng, chưa có cờ riêng.
- Tìm Part qua `get_quiz_with_details` có N+1 query (khoảng 15–25 query/quiz listening). Gọi lẻ từng câu thì chấp nhận được; nếu bot gọi hàng loạt thì đổi sang 1 query join `question → question_set → quiz_part`.
- Với gap-filling, `answer_zone` là thước đo của API (vùng 5 câu trước câu chốt tới 4 câu sau), prompt gap-filling không gửi vùng này cho AI.

## Nhật ký

- 2026-11-10 — bước 1→3 — tạo nhánh `feat/listening-builder-diagnose` từ `main` mới nhất, đọc `app-context/`, viết plan, chờ duyệt — làm lại: không
- 2026-11-10 — bước 3→4 — chốt: dùng vùng đáp án của builder thay ngưỡng cố định, gọi thẳng `_build_question_context`, Redis bằng docker — làm lại: bỏ ngưỡng 15 dòng / ± 8 dòng đề xuất ban đầu, người dùng muốn giữ cách kiểm như trước
- 2026-11-10 — bước 4→5 — code xong, review 7 phát hiện, sửa 6, ghi 1 vào ngoài phạm vi; giữ vùng đáp án cho gap-filling theo plan đã duyệt dù reviewer gợi ý bỏ — làm lại: không
- 2026-11-10 — bước 5→7 — test local trên DB staging đạt hết; sửa thêm câu chữ cờ `AUDIO_INVALID` sau khi soát dữ liệu thật (thiếu audio, không phải audio đảo); cập nhật `ai-bot-guide.md`, `api.md` — làm lại: không
