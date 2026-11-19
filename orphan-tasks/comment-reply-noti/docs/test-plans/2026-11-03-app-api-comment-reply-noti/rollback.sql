-- Xoá data test YP-1474 tạo ngày 2026-11-03 (local trỏ DB staging), chỉ theo id.
BEGIN;
DELETE FROM public.notification WHERE id IN (40639, 40640);
DELETE FROM public.comment_v2 WHERE id IN (7200, 7201, 7202, 7203, 7204);
DELETE FROM public.comment_v2 WHERE id IN (7198, 7199);
COMMIT;
