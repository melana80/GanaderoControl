-- Private animal-photo storage, isolated by the authenticated user's finca.
-- Run once after 20261202195000_initial_schema_public_only.sql.
-- Do not run against a shared/production project without reviewing its data.

BEGIN;

INSERT INTO storage.buckets
  (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  ('animal-photos', 'animal-photos', false, 10485760,
   ARRAY['image/jpeg', 'image/png', 'image/webp'])
ON CONFLICT (id) DO UPDATE
SET public = false,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

CREATE POLICY animal_photos_select_own ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'animal-photos'
    AND cardinality(storage.foldername(name)) = 2
    AND (storage.foldername(name))[1] =
        (SELECT public.current_user_finca_id())::text
    AND EXISTS (
      SELECT 1
      FROM public.animales AS a
      WHERE a.finca_id = (SELECT public.current_user_finca_id())
        AND a.id::text = (storage.foldername(name))[2]
    )
  );

CREATE POLICY animal_photos_insert_own ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'animal-photos'
    AND cardinality(storage.foldername(name)) = 2
    AND (storage.foldername(name))[1] =
        (SELECT public.current_user_finca_id())::text
    AND EXISTS (
      SELECT 1
      FROM public.animales AS a
      WHERE a.finca_id = (SELECT public.current_user_finca_id())
        AND a.id::text = (storage.foldername(name))[2]
    )
  );

CREATE POLICY animal_photos_update_own ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'animal-photos'
    AND cardinality(storage.foldername(name)) = 2
    AND (storage.foldername(name))[1] =
        (SELECT public.current_user_finca_id())::text
    AND EXISTS (
      SELECT 1
      FROM public.animales AS a
      WHERE a.finca_id = (SELECT public.current_user_finca_id())
        AND a.id::text = (storage.foldername(name))[2]
    )
  )
  WITH CHECK (
    bucket_id = 'animal-photos'
    AND cardinality(storage.foldername(name)) = 2
    AND (storage.foldername(name))[1] =
        (SELECT public.current_user_finca_id())::text
    AND EXISTS (
      SELECT 1
      FROM public.animales AS a
      WHERE a.finca_id = (SELECT public.current_user_finca_id())
        AND a.id::text = (storage.foldername(name))[2]
    )
  );

CREATE POLICY animal_photos_delete_own ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'animal-photos'
    AND cardinality(storage.foldername(name)) = 2
    AND (storage.foldername(name))[1] =
        (SELECT public.current_user_finca_id())::text
    AND EXISTS (
      SELECT 1
      FROM public.animales AS a
      WHERE a.finca_id = (SELECT public.current_user_finca_id())
        AND a.id::text = (storage.foldername(name))[2]
    )
  );

COMMIT;
