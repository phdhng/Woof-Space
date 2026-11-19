BEGIN;
DELETE FROM public.notification WHERE id IN (41301, 41302, 41303);
DELETE FROM public.comment_v2 WHERE id IN (7225, 7227);
DELETE FROM public.comment_v2 WHERE id = 7226;
COMMIT;
