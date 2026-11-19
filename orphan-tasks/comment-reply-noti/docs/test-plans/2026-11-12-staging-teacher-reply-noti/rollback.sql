BEGIN;
DELETE FROM public.notification WHERE id IN (41151, 41152);
DELETE FROM public.comment_v2 WHERE id = 7223;
COMMIT;
