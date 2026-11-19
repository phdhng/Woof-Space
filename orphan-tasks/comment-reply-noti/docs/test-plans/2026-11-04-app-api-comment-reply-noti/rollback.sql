-- Xoá data test YP-1474 tạo ngày 2026-11-04 (local trỏ DB staging), chỉ theo id.
BEGIN;
DELETE FROM public.notification WHERE id IN (40689);
DELETE FROM public.comment_v2 WHERE id IN (7206, 7207, 7208);
COMMIT;
