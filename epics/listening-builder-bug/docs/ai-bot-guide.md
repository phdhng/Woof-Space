# Hướng dẫn xử lý bug Listening Builder (cho bot AI)

Tài liệu này đủ để một bot AI tự nhận report lỗi Listening Builder (guided retry), kiểm tra dữ liệu, xác định loại lỗi, sinh lại builder và xác nhận kết quả.

## 0. Phạm vi và quyền của bot

Giả định khi viết tài liệu (team chỉnh lại nếu bot được cấp khác):

- Bot gọi được API production `api.youpass.vn` (đọc) và `app-agents.youpass.vn` (sinh builder) bằng access token.
- Bot **không chạy script**. Mọi việc đối chiếu dữ liệu làm qua API chẩn đoán (mục 4.1); bot chỉ cần gọi HTTP và đọc JSON.
- Bot đọc DB production chỉ bằng `SELECT` nếu được cấp; không tự `UPDATE`/`DELETE`. Lỗi cần sửa DB thì bot hỏi lại hoặc soạn SQL kèm câu kiểm tra, người trong team chạy.
- Lỗi thuộc nhóm đã biết (mục 5) thì bot tự sinh lại builder rồi kiểm lại. Lỗi chưa có trong danh mục thì dừng, gửi chẩn đoán cho người.

## 1. Builder là gì, dữ liệu đi từ đâu

Listening Builder (feature "Guided Retry") là chuỗi bước luyện tập học sinh làm lại sau khi sai 1 câu listening. Mỗi câu hỏi có 1 **practice flow** gồm nhiều **practice step**, mỗi step có nhiều **practice question**.

Luồng sinh dữ liệu:

```
file audio của Part
  → Deepgram (transcript + thời gian từng từ + nhãn người nói)
  → cây vocab của Part: level 1 = đoạn, level 2 = câu (vocab_linking.meta = {from, to, speaker})
  → QC gán question.locate_info (đoạn/câu chứa đáp án)
  → app-agents-service gọi AI sinh nội dung từng step
  → practice_flow / practice_step / practice_question
  → FE phát audio đoạn [audio_start, audio_end] trên file audio của Part
```

Điểm quan trọng:

- `audio_start` / `audio_end` của câu dictation **luôn lấy từ `meta.from` / `meta.to` của câu transcript** mà AI chọn. AI chỉ chọn câu, không tự sinh thời gian. Vì vậy audio luôn khớp chữ của câu đó; lỗi thường là **chọn sai câu**, không phải lệch thời gian.
- `practice_flow` gắn theo `question_id`, **không theo quiz**. Một câu hỏi có thể thuộc nhiều quiz (vd question `24192` thuộc quiz 11375, 6583, 6615, 7410) và mọi quiz dùng chung 1 flow. Sinh lại 1 lần là cả các quiz đều nhận bản mới.

## 2. Thiết lập

| Biến | Giá trị |
|---|---|
| `api_url` | `https://api.youpass.vn` |
| `agents_url` | `https://app-agents.youpass.vn` |
| `token` | Access token đăng nhập admin, lấy từ header `authorization` khi thao tác ở `https://admin.ielts1984.vn` |

- Token sống khoảng 30 giờ. Lỗi `401 Token expired` hoặc `token signature is invalid` ⇒ xin token mới, không thử lại.
- API chẩn đoán và API sinh builder không cần gói PRO. Riêng `GET /v1/practice-flows` (mục 4.3, tuỳ chọn) cần tài khoản có gói **YouPass PRO**, nếu không trả `400 you_have_no_subscription`.
- Không ghi token vào file, log hay báo cáo.

## 3. Quy trình xử lý 1 report

Report thường có dạng:

```
REPORT BUILDER AUDIO ➤ order_question: 15 - quiz_id : 11375 - flow_id: 590 - question_id: 24192 - practice_question: 180880 - reason: Audio không đúng với transcript
```

hoặc mô tả tự do kiểu "phần nghe chép câu 15 đề 11375 lấy nhầm câu thoại của câu 19".

Các bước:

1. **Xác định câu hỏi:** report thường có sẵn `question_id`. Chỉ có `quiz_id` và số thứ tự câu thì tìm `question_id` theo mục 4.3.
2. **Chẩn đoán:** gọi API chẩn đoán (mục 4.1). Ghi lại `flow_id`, các cờ và các dòng transcript mà từng câu đang dùng.
3. **Đối chiếu** theo mục 4.2: đọc cờ máy móc, rồi tự đánh giá phần ngữ nghĩa theo tiêu chí từng dạng; xếp lỗi vào 1 loại trong mục 5.
4. **Xử lý:**
   - Loại lỗi có hướng xử lý "Sinh lại" ⇒ gọi API mục 6, chờ xong, gọi lại API chẩn đoán trên flow mới.
   - Loại lỗi cần sửa data / sửa tay ⇒ soạn SQL theo mục 7, gửi người.
   - Không khớp loại nào ⇒ dừng, báo người theo mẫu mục 9.
5. **Báo cáo** theo mẫu mục 9: trước khi sửa thế nào, đã làm gì, sau khi sửa thế nào.

## 4. Cách kiểm tra

### 4.1 API chẩn đoán

```bash
curl --location '{{agents_url}}/v1/guided-retry/diagnose?quiz_id={{quiz_id}}&question_id={{question_id}}' \
--header 'Authorization: Bearer {{token}}'
```

- Chỉ đọc, gọi bao nhiêu lần cũng được. Mọi role trừ học sinh (END_USER) đều gọi được.
- Lỗi: `400` thiếu / sai kiểu tham số, `404` quiz không tồn tại hoặc câu không thuộc quiz, `401` token hỏng, `403` role không đủ quyền.

Response `data`:

| Trường | Ý nghĩa |
|---|---|
| `question` | `id`, `order` (số câu trong đề), `type`, `text` (tên item / câu hỏi), `correct_answers`, `part_id`, `passage` (Part 1–4; Part 1, 3 là hội thoại), `question_set` |
| `locate` | `paragraph_ranges` (QC gán) và `lines`: các dòng transcript tương ứng, vd `["L30"]` |
| `answer_zone` | Vùng đáp án `{from_line, to_line}`, đúng vùng builder dùng khi sinh (với gap-filling là vùng 5 dòng trước câu chốt tới 4 dòng sau). `null` khi không đọc được locate_info |
| `flows[]` | Các practice flow của câu (thường 1): `flow_id`, `feature_code` (dạng builder), `created_at`, `steps[]` |
| `flows[].steps[].questions[]` | Từng practice question: `practice_question_id`, `type`, `content`, `options`, `correct_answers`, `explanation`, `audio` (`[start, end]` hoặc `null`), `lines` (các dòng transcript mà audio rơi vào, kèm `from`, `to`, `speaker`, `text`), `in_locate` (audio có chứa dòng locate), `in_answer_zone` (audio nằm trọn trong vùng đáp án) |
| `flags[]` | Cờ máy móc: `code`, `practice_question_id` (hoặc `null` nếu cờ của cả flow), `detail` |
| `transcript_window` | Các dòng của vùng đáp án, kèm `speaker` (chỉ có ở hội thoại) — dùng để tự đánh giá nội dung |

Đánh số dòng `L` giống hệt cách builder đánh số trong prompt gửi AI, nên dùng thẳng số dòng này khi báo cáo và khi đối chiếu `builder_token_log`.

### 4.2 Đọc kết quả

**Cờ máy móc** (server tự tính):

| Cờ | Ý nghĩa | Thường ứng với |
|---|---|---|
| `NO_FLOW` | Câu chưa có builder | Sinh mới (mục 6) |
| `MULTIPLE_FLOWS` | Câu có nhiều flow (bị nhân bản) | Sinh lại theo câu hỏi (sinh lại xoá hết flow cũ) |
| `NO_LOCATE_INFO` | Không đọc được vùng đáp án (thiếu, trỏ ngoài transcript, hoặc dạng `MULTIPLE_CHOICE_MANY`) | Mục 5.9 nếu là MCQ many; còn lại báo người kiểm locate_info |
| `AUDIO_INVALID` | Câu dictation / nghe hiểu thiếu audio hoặc audio rỗng | Sinh lại; vẫn còn thì mục 5.8 |
| `DICTATION_MISSING_LOCATE_LINE` | Không câu dictation nào chứa dòng locate (câu chốt đáp án) | 5.1, 5.2, 5.3 |
| `AUDIO_OUTSIDE_ANSWER_ZONE` | Audio của 1 câu nằm ngoài vùng đáp án | 5.1, 5.2, 5.3 |
| `HIGHLIGHT_NO_KEYWORD_OPTIONS` | Câu highlight chỉ có option là ô trống | 5.5 |
| `CORRECT_ANSWER_NOT_IN_OPTIONS` | Đáp án của câu không nằm trong các option | Dữ liệu hỏng, sinh lại |
| `SPEAKER_LABEL_LEAK` | Nội dung chứa nhãn `(Speaker N)` | Sinh lại |

**Phần bot tự đánh giá** (server không gắn cờ): đọc `content`, `explanation` của từng câu cùng `lines` và `transcript_window`, theo tiêu chí ở mục 4.4 — giải thích có khớp transcript không, gán đúng người nói không, có lộ đáp án ở bước trước bước chọn đáp án không, giải thích MAP có mô tả vị trí hợp lý không.

**Không có cờ chưa chắc là đúng.** Cờ chỉ bắt lỗi chọn sai câu / thiếu dữ liệu. Câu bị report vì nội dung (giải thích sai, đảo người nói) sẽ không có cờ — phải đọc nội dung.

**Kiểm locate_info trước khi tin cờ.** Vùng đáp án dựa trên locate_info do QC gán. Đọc `transcript_window`: nếu đáp án đúng (`question.correct_answers`) không được nhắc tới trong vùng đó thì locate_info sai ⇒ dừng, báo người (mục 9), không sinh lại.

### 4.3 Tìm `question_id` và dữ liệu thô (khi cần)

Report chỉ có `quiz_id` và số câu thì lấy `question_id` từ chi tiết quiz (câu có `order` = số câu):

```bash
curl --location '{{api_url}}/v1/quizzes/{{quiz_id}}?included_vocabs=true' \
--header 'Authorization: Bearer {{token}}'
```

`data.parts[].question_sets[].questions[]` có `id`, `order`, `text`. Response này rất lớn (gồm toàn bộ transcript), chỉ dùng để tra `question_id`; việc đối chiếu luôn qua API chẩn đoán.

Practice flow như học sinh thấy (cần tài khoản có gói PRO):

```bash
curl --location '{{api_url}}/v1/practice-flows?quiz_id={{quiz_id}}&question_id={{question_id}}' \
--header 'Authorization: Bearer {{token}}'
```

### 4.4 Tiêu chí đúng của từng dạng

`flows[].feature_code` cho biết dạng:

| feature_code | Các step | Tiêu chí đúng |
|---|---|---|
| `listening_gap_filling` | 1. Đoán từ loại + highlight keyword · 2. Nghe hiểu flow (INFORMATION, có audio) · 3. Dictation câu chứa đáp án · 4. Gõ đáp án + giải thích | Câu dictation chứa đáp án và nằm trong vùng locate_info; bước 2 là các câu ngay trước câu dictation; câu highlight có option là các cụm chữ của đề (không phải chỉ có gap `______`) và `correct_answers` là chữ cái option |
| `listening_matching` | 1. Highlight câu hỏi · 2. Từ khoá từng option · 3. Dictation · 4. Chọn đáp án + giải thích | Dictation nằm trong đoạn bàn về item, có câu chốt đáp án (locate_info); nhãn từng câu (câu dẫn / bẫy / manh mối) khớp với option; giải thích bước 3 không nêu chữ cái option đúng |
| `listening_map_diagram_label` | 1. Dictation chỉ đường · 2. Chọn vị trí (3 option) | Dictation là chỉ dẫn tới đúng địa điểm của câu (`question.text`), có câu locate_info; không lấy chỉ dẫn của địa điểm khác |
| `listening_multiple_choice_one` | 1. Highlight câu hỏi · 2. Highlight option · 3. Dictation theo từng nhóm + xét từng option đúng/sai | Các đoạn dictation nằm trong phần bàn về câu hỏi này; mỗi option được nhắc có 1 nhóm; kết luận đúng/sai khớp đáp án |

Với mọi dạng, kiểm thêm:

- **Người nói:** trong hội thoại (Part 1, 3), giải thích phải gán đúng ai nói câu nào. Đối chiếu `speaker` trong `lines` / `transcript_window` và câu gọi tên (vd Speaker 1 nói "It's yours, Kieran" ⇒ Speaker 1 không phải Kieran).
- **Lộ đáp án:** ở các bước trước bước chọn đáp án, giải thích không được nêu chữ cái option đúng hay câu kiểu "đây là đáp án".
- **Không lọt nhãn:** nội dung không được chứa chuỗi `(Speaker N)`.

## 5. Danh mục lỗi đã biết

Mốc merge vào `main` của app-agents-service (deploy production ngay sau đó): 5.1 và 5.5 ngày **05/10/2026** (PR #114), 5.2 và 5.3 ngày **07/10/2026** (PR #121), 5.4 ngày **07/10/2026** (PR #122). Flow có `practice_flow.created_at` trước các mốc này có thể mang lỗi cũ.

### 5.1 Dictation / bước 2–4 lấy nhầm câu khi đáp án lặp lại trong Part

- **Triệu chứng:** đáp án (vd "restaurant") xuất hiện nhiều lần trong Part; builder lấy lần nhắc ở phần câu hỏi khác (thường là lần cuối cùng), nên bước nghe hiểu, dictation, giải thích đều nói chuyện khác.
- **Nhận diện:** audio dictation nằm ngoài vùng locate_info và ngoài đoạn của question set.
- **Nguyên nhân:** code cũ chọn câu khớp chữ **cuối cùng** trong cả Part. Đã sửa: ưu tiên câu khớp nằm trong `locate_info`.
- **Xử lý:** sinh lại. Ví dụ: quiz 12198, question 55201 / 55204 / 55206.

### 5.2 Dictation MATCHING / MAP / MCQ one lấy nhầm đoạn, gán sai vai trò câu

- **Triệu chứng:** item được nhắc ở nhiều chỗ (vd "impact test" ở cả phần Q21–25 và Q26–30), dictation lấy đoạn sai; hoặc đúng đoạn nhưng thiếu câu chốt, gọi bẫy là manh mối và ngược lại.
- **Nguyên nhân:** prompt cũ chỉ gửi tên item và toàn bộ transcript, không có vùng đáp án, option hay đáp án đúng. Đã sửa: gửi kèm vùng đáp án theo locate_info (bắt buộc có câu chốt), option và đáp án dùng nội bộ.
- **Xử lý:** sinh lại. Ví dụ: quiz 12588, question 56612.

### 5.3 Dictation MAP là chỉ dẫn của địa điểm khác

- **Triệu chứng:** dictation của câu "School" là đoạn nói về "Supermarket"; bước chọn vị trí vẫn đúng.
- **Nguyên nhân:** prompt MAP cũ không có tên địa điểm (chỉ ghi "Question 15"), AI chọn bừa. Đã sửa: dùng `question.text` làm tên địa điểm và khoá vùng đáp án.
- **Xử lý:** sinh lại. Ví dụ: quiz 11375, question 24192 (flow 590 ⇒ 12465). Mọi câu MAP có flow sinh trước 07/10 đều có nguy cơ này.

### 5.4 Giải thích đảo người nói trong hội thoại

- **Triệu chứng:** giải thích gán lời của người này cho người kia (vd ghi Kieran nói "That's yours", thực tế là Zara).
- **Nguyên nhân:** transcript gửi AI không có nhãn người nói. Đã sửa: hội thoại (≥ 2 người nói, không tính Speaker 0) được gắn `(Speaker N)` ở từng dòng.
- **Xử lý:** sinh lại. Nếu vẫn sai, kiểm `meta.speaker` của các câu liên quan: Deepgram đôi khi gán nhầm 1 câu, khi đó sửa tay giải thích (mục 7).

### 5.5 Câu highlight (bước 1, câu 2) chỉ có option là ô trống

- **Triệu chứng:** dạng gap-filling, câu "Bạn nên highlight từ nào..." có 1 option duy nhất là `<span class="gap-placeholder"...>______</span>` hoặc `______`, `correct_answers` là chữ đáp án (vd `['restaurant']`).
- **Nguyên nhân:** đề dạng "Label the plan" lưu là `GAP_FILLING`, dòng chứa ô trống không có chữ nên không có keyword. Đã sửa: dòng gap không có chữ thì không sinh câu highlight.
- **Xử lý:** sinh lại, hoặc gỡ câu highlight bằng SQL (mục 7.1). Ví dụ: quiz 12198, question 55201–55207.

### 5.6 MAP: giải thích distractor mô tả sai vị trí trên bản đồ (chưa sửa)

- **Triệu chứng:** đáp án đúng, nhưng giải thích option sai ghi vị trí không khớp ảnh map (vd "B là shop", "C dẫn ra bể bơi"); hai lần sinh có thể mâu thuẫn nhau.
- **Nguyên nhân:** prompt không gửi ảnh bản đồ, AI đoán vị trí các chữ cái.
- **Xử lý:** sinh lại **không** chắc sửa được. Mở ảnh map (trong `question_set.description`) đối chiếu, sửa tay giải thích (mục 7.2) và báo người. Ví dụ: quiz 13359, question 35710.

### 5.7 Lỗi transcript gốc (không sửa bằng sinh lại)

- **Triệu chứng:** câu dictation sai chính tả so với audio (vd "yoga and pilots" thay vì "pilates"), học sinh gõ đúng vẫn bị chấm sai.
- **Nguyên nhân:** `value` của câu vocab level 2 sai từ đầu.
- **Xử lý:** sửa `vocab.value` của câu đó (mục 7.3), rồi sinh lại câu hỏi.

### 5.8 Audio thiếu chữ đầu / cuối, lệch nhẹ (CLIP)

- **Triệu chứng:** đúng câu nhưng audio cắt mất vài chữ đầu hoặc cuối; `audio_start/audio_end` lệch so với `meta.from/to` của câu dưới khoảng 1.5 giây.
- **Nguyên nhân:** sai số biên câu của Deepgram trong `vocab_linking.meta`, hoặc flow sinh trước khi meta được đồng bộ lại.
- **Xử lý:** không tự xử lý; báo người. Có 2 công cụ sửa hậu kỳ theo Part (người chạy): `POST {{agents_url}}/v1/parts/{{part_id}}/vocab/sync-sentence-times` (đồng bộ lại meta từ Deepgram) và `POST {{agents_url}}/v1/parts/{{part_id}}/guided-retry/fix-audio-times` (đẩy meta mới xuống practice_question).

### 5.9 `MULTIPLE_CHOICE_MANY` lấy nhầm đoạn (chưa sửa)

- **Triệu chứng:** giống 5.1/5.2 nhưng ở dạng chọn nhiều đáp án.
- **Nguyên nhân:** locate_info của dạng này lưu lồng theo đáp án nên code chưa đọc được, vẫn chọn câu khớp cuối cùng.
- **Xử lý:** thử sinh lại 1 lần; nếu vẫn sai thì báo người.

## 6. Sinh lại builder

### 6.1 Theo câu hỏi

```bash
curl --location '{{agents_url}}/v1/builder-batches' \
--header 'Authorization: Bearer {{token}}' \
--header 'Content-Type: application/json' \
--data-raw '{"skill":"listening","kind":"by_question","quiz_id":{{quiz_id}},"question_ids":[{{question_id}}]}'
```

- Trả `202` với `{"data": {"batch_id": <id>}}`. Chạy nền.
- **Luôn xoá builder cũ** của các câu được chọn rồi sinh mới.
- `question_ids` phải thuộc `quiz_id`; nhiều câu cùng quiz gửi chung 1 lần.
- Gửi trùng (cùng người, quiz, nhóm câu) trong thời gian ngắn thì nhận lại `batch_id` cũ, không chạy lại.
- Câu dùng chung nhiều quiz: chỉ gọi cho 1 quiz. **Không gọi lặp cho từng quiz** — chỉ tốn lượt AI và có thể ghi đè bản vừa đúng.

### 6.2 Theo cả quiz

```bash
curl --location '{{agents_url}}/v1/builder-batches' \
--header 'Authorization: Bearer {{token}}' \
--header 'Content-Type: application/json' \
--data-raw '{"skill":"listening","kind":"batch","quiz_ids":[{{quiz_id}}]}'
```

Chỉ dùng khi người yêu cầu sinh lại cả đề.

### 6.3 Theo dõi và chạy lại mục lỗi

```bash
curl --location '{{agents_url}}/v1/builder-batches/{{batch_id}}' \
--header 'Authorization: Bearer {{token}}'
```

Gọi lặp (cách nhau ≥ 30 giây) tới khi mọi mục xong. Mục lỗi có `error_raw`. Chạy lại mục lỗi:

```bash
curl --location '{{agents_url}}/v1/builder-batches/{{batch_id}}/retry' \
--header 'Authorization: Bearer {{token}}' \
--header 'Content-Type: application/json' \
--data-raw '{"all_failed":true}'
```

### 6.4 Xác nhận sau khi sinh

1. Gọi lại API chẩn đoán (mục 4.1): `flows` phải còn đúng 1 flow với `flow_id` mới (lớn hơn). Flow gắn theo câu hỏi nên các quiz dùng chung câu đó cùng nhận flow mới; API chẩn đoán trả theo câu hỏi nên gọi 1 lần là đủ.
2. Kiểm lại toàn bộ theo mục 4.2 và 4.4, không chỉ chỗ bị report: lần sinh mới có thể sinh lỗi khác ở bước khác (vd 5.4, 5.6).
3. Flow mới vẫn giống hệt flow cũ ⇒ có thể bản sửa chưa chạy (deploy chưa xong). Kiểm `builder_token_log` (mục 8) xem prompt có phần mới không trước khi kết luận AI làm sai.
4. Sinh lại tối đa 2 lần cho cùng 1 câu. Vẫn sai ⇒ dừng, báo người.

## 7. Sửa tay bằng SQL (bot soạn, người chạy)

Luôn đưa kèm câu `SELECT` kiểm tra và bọc trong transaction.

### 7.1 Gỡ câu highlight lỗi khỏi step

```sql
BEGIN;
SELECT id, practice_step_id, type, sort, options, correct_answers
FROM practice_question
WHERE id IN ({{practice_question_ids}});
-- kỳ vọng: đúng số dòng, type = 'HIGHLIGHT'

UPDATE practice_question
SET practice_step_id = NULL
WHERE id IN ({{practice_question_ids}});
COMMIT; -- hoặc ROLLBACK nếu số dòng không khớp
```

### 7.2 Sửa giải thích của 1 option

`explanation` là mảng JSON `[{"value": "<option>", "explanation": "<html>"}]`.

```sql
BEGIN;
SELECT id, explanation FROM practice_question WHERE id = {{practice_question_id}};

UPDATE practice_question
SET explanation = (
  SELECT jsonb_agg(
    CASE WHEN e->>'value' = '{{option}}'
         THEN jsonb_set(e, '{explanation}', to_jsonb('{{noi_dung_moi}}'::text))
         ELSE e END)
  FROM jsonb_array_elements(explanation::jsonb) e
)
WHERE id = {{practice_question_id}};
COMMIT;
```

Chạy thử trong transaction rồi `SELECT` lại trước khi `COMMIT`; nếu Postgres báo lệch kiểu `json`/`jsonb`, ép kiểu kết quả `jsonb_agg(...)` về đúng kiểu của cột `explanation`.

### 7.3 Sửa chữ của câu transcript

```sql
BEGIN;
SELECT v.id, v.value, vl.part_id, vl.meta
FROM vocab v JOIN vocab_linking vl ON vl.vocab_id = v.id
WHERE vl.part_id = {{part_id}} AND vl.level = 2 AND v.value ILIKE '%{{doan_chu_sai}}%';

UPDATE vocab SET value = '{{cau_dung}}' WHERE id = {{vocab_id}};
COMMIT;
```

Sau đó sinh lại các câu hỏi dùng câu này.

## 8. Bảng DB tham khảo (chỉ đọc)

| Bảng | Nội dung | Cột cần chú ý |
|---|---|---|
| `quiz`, `part`, `question_set`, `question` | Đề, Part, nhóm câu, câu hỏi | `part.passage`, `part.file_id` (audio), `question.locate_info`, `question.correct_answers` |
| `vocab`, `vocab_linking` | Cây transcript của Part | `vocab_linking.level` (1 đoạn, 2 câu), `vocab_linking.part_id`, `vocab_linking.meta` (`from`, `to`, `speaker`), `vocab.value` |
| `practice_flow` | Builder của 1 câu hỏi | `id` (flow_id), `question_id`, `created_at` (so với mốc ở mục 5) |
| `practice_step` | Các bước | `practice_flow_id`, `type`, `sort` |
| `practice_question` | Câu trong bước | `practice_step_id`, `type`, `content`, `options`, `correct_answers`, `explanation`, `audio_start`, `audio_end` |
| `builder_generation_batch`, `builder_generation_batch_item` | Lần chạy sinh builder | `status`, `question_ids`, `migrate_process_id`, `error_category`, `error_raw` |
| `migrate_process` | Kết quả sinh trước khi import | `status`, `structure` |
| `builder_token_log` | Input/output từng lần gọi AI | `question_id`, `step_name`, `input`, `output`, `created_at` |

Flow của 1 câu và thời điểm sinh:

```sql
SELECT id, question_id, created_at FROM practice_flow WHERE question_id = {{question_id}};
```

Prompt của lần sinh gần nhất có phần mới không:

```sql
SELECT id, created_at, step_name,
       input::text LIKE '%<answer_zone>%' AS has_answer_zone,
       input::text LIKE '%(Speaker %'     AS has_speaker_labels
FROM builder_token_log
WHERE question_id = {{question_id}}
ORDER BY created_at DESC
LIMIT 10;
```

`step_name` theo dạng: `generate_matching_dictation`, `generate_map_dictation`, `generate_mcq_transcript_analysis`, `generate_matching_answer_selection`, `generate_map_answer_selection`, `generate_keyword_highlight_p1` / `_p4`...

## 9. Khi nào dừng và mẫu báo cáo

Dừng, không tự sinh lại, báo người khi:

- Lỗi không khớp loại nào ở mục 5.
- Lỗi thuộc 5.6, 5.7, 5.8 (cần sửa tay / sửa data).
- `locate_info` của câu trỏ sai chỗ (đáp án không nằm trong vùng đó): sinh lại sẽ khoá vào chỗ sai.
- Đã sinh lại 2 lần vẫn sai.
- API trả lỗi khác 401/400 subscription (vd 500), hoặc batch có mục lỗi sau khi chạy lại.

Mẫu báo cáo:

```
Câu: quiz {{quiz_id}} · câu {{order}} · question {{question_id}} · dạng {{feature_code}}
Report: {{nội dung report}}

Trước khi sửa (flow {{flow_cu}}):
- Bước X: audio [a–b] = L.., nội dung ...; vùng đáp án locate_info = L..
- Kết luận: lỗi {{mục 5.x}}, nguyên nhân ...

Đã làm: sinh lại (batch {{batch_id}}) / soạn SQL / dừng chờ người

Sau khi sửa (flow {{flow_moi}}):
- Bước X: ... ✅ / ❌
- Quiz dùng chung đã kiểm: ...
Việc còn lại cho người: ...
```
