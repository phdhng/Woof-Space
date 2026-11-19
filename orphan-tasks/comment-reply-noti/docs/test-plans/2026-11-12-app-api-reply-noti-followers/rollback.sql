-- Xoá data test YP-1474 tạo ngày 2026-11-12 (local trỏ DB staging), chỉ theo id.
BEGIN;
DELETE FROM public.notification WHERE id IN (41096, 41097);
DELETE FROM public.comment_v2 WHERE id IN (7215, 7216);
COMMIT;
