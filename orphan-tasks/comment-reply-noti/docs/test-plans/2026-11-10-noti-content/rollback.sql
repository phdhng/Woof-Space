-- Xoá data test YP-1474 tạo ngày 2026-11-10 (local trỏ DB staging), chỉ theo id.
BEGIN;
DELETE FROM public.notification WHERE id IN (40997, 40998);
DELETE FROM public.comment_v2 WHERE id IN (7211, 7212);
COMMIT;
