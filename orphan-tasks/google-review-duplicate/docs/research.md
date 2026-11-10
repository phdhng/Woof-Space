# Chẩn đoán: review Google bị lưu trùng khi cào lại

Snapshot 2026-11-03, repo `app-agents-service` @ `fix/google-scrape-upload-file` (`ebff773`). Môi trường: production (người dùng tự chạy query chỉ đọc), staging (chỉ đọc). Kết quả query production: [Q1](Q1-result.md), [Q2](Q2-result.md), [Q3](Q3-result.md), [Q4](Q4-result.md), [Q5](Q5-result.md), [Q-URL](Q-url-result.md).

## Triệu chứng

Production có 235 nhóm trùng (cùng `section`, `meta.name`, `meta.rating`, `content`), 439 bản thừa. Staging không có nhóm trùng nào.

Mỗi bản thừa được gán cho lượt cào đã insert nó (ghép Q4 với Q5, cách ghép ở mục Bằng chứng):

| Nguyên nhân | Lượt cào (activity_log) | Ngày | Bản thừa |
|---|---|---|---|
| 1. Đọc review cũ lỗi, trả rỗng | `241357`, `248684`, `250479`, `252226` | 17/07 - 10/08/2026 | 404 |
| 2. URL review thay đổi | `287549` | 31/10/2026 | 28 |
| 3. Hai lượt cào chạy chồng | `231350` (chạy cùng `231351`) | 25/06/2026 | 6 |
| Chưa rõ (`created_time` khác) | `226605` | 15/06/2026 | 1 |

Phân theo section: `1984_user_review` 323 bản thừa, `user_achievement` 116.

## Code liên quan

Code hiện tại (`ebff773`):
- `app/services/google_review_service.py:64` — mỗi request `/v1/google-reviews/scrape` mở 1 thread nền, không kiểm có lượt cào nào đang chạy cho cùng platform.
- `app/services/google_review_service.py:505` `_filter_reviews` — đọc review của section (`:508`), khớp theo `reference_url` (`:516`), rồi theo (`meta.name`, `created_time`) (`:526`).
- `app/services/google_review_service.py:583-588` — khớp được theo (tên, thời gian) nhưng URL khác thì bỏ khớp, coi là review mới.
- `app/repositories/google_review_repository.py:66` `get_all_reviews` — lỗi thì `raise`.
- `comment_v2` không có unique constraint trên `reference_url` hay (`section`, `meta.name`, `created_time`).

Code chạy production từ `e1b33ce` (03/02/2026) tới trước `0f61226` (17/08/2026):
- `get_all_reviews` bắt mọi exception, ghi log rồi `return []`.
- `_update_scrape_status` bắt mọi exception, chỉ ghi log.
- Đọc review cũ, cập nhật trạng thái và insert dùng chung 1 session, mở trước khi gọi Apify.

## Nguyên nhân

### 1. Đọc review cũ lỗi nhưng trả về danh sách rỗng (404/439 bản thừa, đã hết từ `0f61226`)

Ở bản code trước `0f61226`, khi query đọc review cũ lỗi (vd kết nối DB bị đóng sau thời gian chờ Apify, kiểu lỗi `SSL connection has been closed unexpectedly`), `get_all_reviews` trả `[]`. `_filter_reviews` coi section là trống nên mọi review đủ điều kiện đều thành review mới và được insert lại.

Cùng lúc, 2 lần ghi `total_reviews_scraped` và `total_new_reviews` vào activity log (cùng session, nằm ngay trước và sau bước lọc) cũng lỗi và bị nuốt. Vì vậy cả 4 lượt cào có chung dấu vết: `total_reviews_scraped = 0`, `total_new_reviews = 0` nhưng `new_reviews_saved` = 92-142, tức gần như toàn bộ review đủ điều kiện trong 200 review cào về. Không lượt cào nào khác trong Q5 có dấu vết này.

Commit `0f61226` đổi `get_all_reviews` sang `raise`, nên từ 17/08/2026 lỗi đọc DB làm lượt cào thất bại thay vì insert trùng (log ngày 22/10 trên local cho thấy đúng hành vi này). Phần còn lại là dọn dữ liệu.

### 2. URL của cùng 1 review thay đổi giữa các lượt cào (28 bản thừa, vẫn đang xảy ra)

Apify trả `reviewUrl` khác nhau cho cùng 1 review ở các lượt khác nhau (Q-URL, review `Gia Bảo Kiều`):

```
...MJHaarMg%7C0d-849p1PBb%7C?hl=en     (id 17057)
...MJHaarMg%7C%7C?hl=en                (id 34232)
...MJHaarMg%7C%7C?hl=en-US             (id 41391)
```

Phần định danh review (`1sCi9DQUlRQUNv...`) giữ nguyên; thay đổi nằm ở đoạn token cuối (`%7C0d-...%7C` hoặc `%7C%7C`) và tham số `hl`. Khớp theo URL trượt; khớp theo (tên, thời gian) thành công nhưng bị `:583-588` bỏ vì URL khác, nên insert bản mới. Lượt `287549` (31/10/2026, code hiện tại) insert 28 bản thừa theo cơ chế này.

### 3. Hai lượt cào chạy chồng (6 bản thừa)

Ngày 25/06/2026 có 11 request cào IELTS1984 trong 4 giây (`231350`-`231360`). `231350` và `231351` cùng chạy hết, cùng đọc DB trước khi lượt kia insert, nên `231350` insert 6 bản trùng với `231351` (các bản trùng có id liền nhau). 9 lượt còn lại thất bại vì Apify không trả dữ liệu. Code hiện tại vẫn không chặn chạy song song.

## Bằng chứng

- **Q2:** 86 nhóm URL khác + `created_time` giống, 148 nhóm URL + `created_time` giống, 1 nhóm `created_time` khác.
- **Q4 + Q5:** thời điểm insert của mỗi bản ước lượng bằng `created_time` của comment thường có id liền trước; gán bản đó cho lượt cào đầu tiên cùng platform, hoàn thành, kết thúc sau mốc này (trong 3 ngày). Số bản thừa theo lượt: `248684` 132, `252226` 127, `250479` 88, `241357` 57, `287549` 28, `231350` 6, `226605` 1. Bản gốc của các nhóm rơi vào các lượt cào bình thường từ 12/2025 tới 07/2026 (mỗi lượt insert vài review mới), hoặc trước khi có activity log (42 bản, trước 11/12/2025).
- **Q5:** chỉ 4 lượt `241357`, `248684`, `250479`, `252226` có `total_reviews_scraped = 0`, `total_new_reviews = 0`, `status = 1`, `new_reviews_saved` 92-142.
- **Q-URL:** 5 bản của 2 review cho thấy đoạn token cuối và `hl` thay đổi, phần định danh review giữ nguyên.
- **Q3/Q5:** `231350` và `231351` bắt đầu cách nhau 1 giây, cả hai `status = 1`.
- **Git:** `get_all_reviews` trả `[]` khi lỗi từ `2632c2f` (18/11/2025) tới `0f61226` (17/08/2026). Nhánh "URL khác thì coi là mới" thêm ở `0f61226`.
- **Staging Q3:** 2 lượt YouPass `19290` và `19291` bắt đầu cách nhau 22 giây.

## Hướng sửa

| Hướng | Thay đổi | Ưu | Nhược / rủi ro |
|---|---|---|---|
| A (nguyên nhân 2) | Khớp theo `reviewId` của Apify (lưu vào `meta`); review cũ chưa có `reviewId` thì khớp theo (tên, thời gian) và bỏ nhánh `:583-588` | Khoá khớp ổn định, không phụ thuộc định dạng URL | Cần xác nhận Apify trả `reviewId` ổn định; review cũ cần khớp dự phòng |
| B (nguyên nhân 2, nhỏ hơn A) | Chuẩn hoá URL trước khi so (bỏ đoạn token sau `%7C` và tham số `hl`), hoặc chỉ bỏ nhánh `:583-588` | Sửa ít | Phụ thuộc định dạng URL của Google, có thể đổi tiếp |
| C (nguyên nhân 3) | Từ chối request cào khi cùng platform đang có lượt `status = 2` cập nhật gần đây | Chặn chạy chồng, chặn bắn request liên tiếp | Lượt chết kẹt ở `status = 2` sẽ chặn nếu không có ngưỡng thời gian |
| D (mọi nguyên nhân) | Unique index trên khoá ổn định sau khi dọn dữ liệu | Chặn ở lớp DB | Cần A trước để có khoá ổn định |
| Dọn dữ liệu | Chạy query ở mục "Dọn dữ liệu trùng" | Xoá 439 bản thừa | Giữ lại bản có vote/reply |

Phương án áp dụng (nhánh `fix/google-scrape-upload-file`):
- Nguyên nhân 2: `_filter_reviews` chỉ khớp review theo (`meta.name`, `created_time`), bỏ hẳn khớp theo URL, giống hành vi trước `0f61226`. `reference_url` vẫn được lưu khi insert. Bước quyết định cập nhật giữ nguyên: cập nhật khi `rating` hoặc `content` khác, hoặc DB thiếu ảnh/avatar mà Google có.
- Nguyên nhân 3: không sửa trong code; việc cào chỉ dùng nội bộ nên tránh bấm cào nhiều lần liên tiếp cho cùng platform.
- Nguyên nhân 1: đã hết từ `0f61226`, chỉ cần dọn dữ liệu.

## Chưa rõ

- 1 nhóm `created_time` khác nhau (5 bản, `1984_user_review`): chưa xem cụ thể, có thể do người viết sửa review.
- Lượt `287549` lưu 95 review mới nhưng chỉ 28 bản trùng y hệt nội dung; 67 bản còn lại có thể là review mới thật hoặc bản trùng có nội dung khác (vd Google dịch, người viết sửa). Kiểm bằng cách tìm review cùng (`meta.name`, `created_time`) mà `content` khác.
- Chưa xác nhận Apify trả `reviewId` ổn định giữa các lượt.

## Query

### Q1 — chi tiết từng nhóm trùng

```sql
WITH g AS (
    SELECT id, section, meta->>'name' AS name, meta->>'rating' AS rating,
           created_time, reference_url, md5(content) AS content_hash,
           COUNT(*) OVER (PARTITION BY section, meta->>'name', meta->>'rating', content) AS cnt
    FROM comment_v2
    WHERE section IN ('user_achievement', '1984_user_review')
      AND meta->>'rating' IS NOT NULL
)
SELECT section, name, rating,
       array_agg(id ORDER BY id)           AS ids,
       array_agg(created_time ORDER BY id) AS created_times,
       COUNT(DISTINCT reference_url)       AS n_url,
       COUNT(DISTINCT created_time)        AS n_time
FROM g
WHERE cnt > 1
GROUP BY section, name, rating, content_hash
ORDER BY min(id);
```

### Q2 — phân loại nhóm trùng

```sql
WITH g AS (
    SELECT section, meta->>'name' AS name, meta->>'rating' AS rating, md5(content) AS content_hash,
           COUNT(*) AS cnt,
           COUNT(DISTINCT reference_url) AS n_url,
           COUNT(DISTINCT created_time)  AS n_time,
           max(id) - min(id)             AS id_gap
    FROM comment_v2
    WHERE section IN ('user_achievement', '1984_user_review')
      AND meta->>'rating' IS NOT NULL
    GROUP BY 1, 2, 3, 4
    HAVING COUNT(*) > 1
)
SELECT CASE
           WHEN n_time > 1 THEN 'created_time khác'
           WHEN n_url > 1  THEN 'URL khác, created_time giống'
           ELSE 'URL và created_time giống'
       END AS nhom,
       COUNT(*) AS so_nhom, SUM(cnt - 1) AS so_ban_thua,
       min(id_gap) AS id_gap_min, max(id_gap) AS id_gap_max
FROM g
GROUP BY 1;
```

### Q3 — các lượt cào chạy chồng thời gian

```sql
SELECT a.id AS run_a, b.id AS run_b,
       a.meta->>'platform' AS platform,
       a.create_at AS a_start, a.update_at AS a_last_update,
       b.create_at AS b_start,
       a.status AS a_status, b.status AS b_status
FROM activity_log a
JOIN activity_log b
  ON b.action = a.action
 AND b.id > a.id
 AND b.create_at < a.update_at
 AND a.meta->>'platform' = b.meta->>'platform'
WHERE a.action = 'GOOGLE_REVIEW_COLLECT'
ORDER BY a.id DESC
LIMIT 20;
```

### Q4 — thời điểm insert ước lượng của từng bản trùng

`comment_v2` không có cột thời điểm insert (`created_time` của review lấy theo ngày đăng trên Google), nên lấy `created_time` của comment thường có id liền trước làm mốc:

```sql
WITH g AS (
    SELECT id, section, meta->>'name' AS name,
           COUNT(*) OVER (PARTITION BY section, meta->>'name', meta->>'rating', content) AS cnt
    FROM comment_v2
    WHERE section IN ('user_achievement', '1984_user_review')
      AND meta->>'rating' IS NOT NULL
)
SELECT g.id, g.section, g.name,
       (SELECT x.created_time FROM comment_v2 x
         WHERE x.id < g.id AND x.meta->>'rating' IS NULL
         ORDER BY x.id DESC LIMIT 1) AS approx_insert_time
FROM g
WHERE g.cnt > 1
ORDER BY g.id;
```

### Q5 — toàn bộ lượt cào

```sql
SELECT id, status, meta->>'platform' AS platform,
       meta->>'total_reviews_scraped' AS scraped,
       meta->>'total_new_reviews' AS new_reviews,
       meta->>'new_reviews_saved' AS saved,
       create_at, update_at, description
FROM activity_log
WHERE action = 'GOOGLE_REVIEW_COLLECT'
ORDER BY id;
```

### Q-URL — URL của các bản trong 1 nhóm

```sql
SELECT id, created_time, reference_url FROM comment_v2 WHERE id IN (17055, 34230, 17057, 34232, 41391);
```

## Dọn dữ liệu trùng

Giữ 1 bản mỗi nhóm (ưu tiên bản có avatar, rồi bản có ảnh, rồi id nhỏ nhất). Không xoá bản có vote hoặc reply: `vote_transaction.comment_id` và `comment_v2.parent_id` trỏ tới `comment_v2.id` mà không có `ON DELETE`, xoá sẽ lỗi khoá ngoại. `quiz_comment_v2` và `comment_v2_files` là `ON DELETE SET NULL`.

Xem trước:

```sql
WITH ranked AS (
    SELECT id, section, meta->>'name' AS name, meta->>'rating' AS rating,
           ROW_NUMBER() OVER (
               PARTITION BY section, meta->>'name', meta->>'rating', content
               ORDER BY (meta->>'avatar' IS NOT NULL) DESC,
                        (attach_images IS NOT NULL AND cardinality(attach_images) > 0) DESC,
                        id ASC
           ) AS rn
    FROM comment_v2
    WHERE section IN ('user_achievement', '1984_user_review')
      AND meta->>'rating' IS NOT NULL
      AND meta->>'name' IS NOT NULL
)
SELECT r.id, r.section, r.name, r.rating,
       EXISTS (SELECT 1 FROM vote_transaction v WHERE v.comment_id = r.id) AS has_vote,
       EXISTS (SELECT 1 FROM comment_v2 c WHERE c.parent_id = r.id)       AS has_reply
FROM ranked r
WHERE r.rn > 1
ORDER BY r.section, r.name;
```

Xoá (chạy trong transaction, kiểm số dòng trước khi `COMMIT`):

```sql
BEGIN;

WITH ranked AS (
    SELECT id,
           ROW_NUMBER() OVER (
               PARTITION BY section, meta->>'name', meta->>'rating', content
               ORDER BY (meta->>'avatar' IS NOT NULL) DESC,
                        (attach_images IS NOT NULL AND cardinality(attach_images) > 0) DESC,
                        id ASC
           ) AS rn
    FROM comment_v2
    WHERE section IN ('user_achievement', '1984_user_review')
      AND meta->>'rating' IS NOT NULL
      AND meta->>'name' IS NOT NULL
)
DELETE FROM comment_v2 c
USING ranked r
WHERE c.id = r.id
  AND r.rn > 1
  AND NOT EXISTS (SELECT 1 FROM vote_transaction v WHERE v.comment_id = c.id)
  AND NOT EXISTS (SELECT 1 FROM comment_v2 p WHERE p.parent_id = c.id)
RETURNING c.id, c.section, c.meta->>'name' AS name;

-- số dòng khớp bản xem trước (trừ bản có vote/reply) thì COMMIT, không thì ROLLBACK
COMMIT;
```
