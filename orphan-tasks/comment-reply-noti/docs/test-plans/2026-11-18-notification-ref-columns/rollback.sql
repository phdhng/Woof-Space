BEGIN;
DELETE FROM public.notification WHERE id IN (41448, 41449);
DELETE FROM public.comment_v2 WHERE id = 7228;
COMMIT;
