-- Ganadero Control: one finca per Supabase Auth user.
-- One-time migration. Run the complete file in one SQL Editor execution.
-- Do not put server keys in Flutter or rerun after a successful COMMIT.
--supabase/migrations/20261202195000_initial_schema.sql

BEGIN;

CREATE TABLE public.perfiles (
  id uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
  nombre_completo text NOT NULL CHECK (btrim(nombre_completo) <> ''),
  correo text,
  telefono text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX perfiles_correo_ci_uidx
  ON public.perfiles (lower(correo))
  WHERE correo IS NOT NULL;

CREATE TABLE public.fincas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_user_id uuid NOT NULL UNIQUE
    REFERENCES auth.users (id) ON DELETE CASCADE,
  nombre text NOT NULL CHECK (btrim(nombre) <> ''),
  area_hectareas numeric(10, 2)
    CHECK (area_hectareas IS NULL OR area_hectareas >= 0),
  direccion text,
  municipio text,
  departamento text,
  pais text NOT NULL DEFAULT 'Ecuador',
  moneda varchar(3) NOT NULL DEFAULT 'USD'
    CHECK (moneda ~ '^[A-Z]{3}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.animales (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  finca_id uuid NOT NULL REFERENCES public.fincas (id) ON DELETE CASCADE,
  codigo text NOT NULL CHECK (btrim(codigo) <> ''),
  nombre text NOT NULL CHECK (btrim(nombre) <> ''),
  tipo text NOT NULL CHECK (tipo IN ('Leche', 'Carne', 'Mixto')),
  raza text NOT NULL CHECK (btrim(raza) <> ''),
  sexo text NOT NULL CHECK (sexo IN ('Hembra', 'Macho')),
  fecha_nacimiento date NOT NULL,
  CONSTRAINT animales_fecha_nacimiento_ck
    CHECK (fecha_nacimiento <= CURRENT_DATE),
  peso_actual_kg numeric(8, 2) NOT NULL DEFAULT 0
    CHECK (peso_actual_kg >= 0),
  madre_nombre text NOT NULL DEFAULT '',
  madre_raza text NOT NULL DEFAULT '',
  padre_nombre text NOT NULL DEFAULT '',
  padre_raza text NOT NULL DEFAULT '',
  foto_path text,
  activo boolean NOT NULL DEFAULT true,
  estado_reproductivo text NOT NULL DEFAULT 'Ideal'
    CHECK (estado_reproductivo IN ('Ideal', 'En gestión', 'Descarte')),
  partos integer NOT NULL DEFAULT 0 CHECK (partos >= 0),
  motivo_estado text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT animales_finca_codigo_uk UNIQUE (finca_id, codigo),
  CONSTRAINT animales_finca_id_uk UNIQUE (finca_id, id),
  CONSTRAINT animales_foto_path_ck CHECK (
    foto_path IS NULL OR
    foto_path ~ ('^' || finca_id::text || '/' || id::text || '/[^/]+$')
  )
);

CREATE TABLE public.producciones (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  finca_id uuid NOT NULL REFERENCES public.fincas (id) ON DELETE CASCADE,
  animal_id uuid NOT NULL,
  fecha date NOT NULL,
  turno text NOT NULL CHECK (turno IN ('Mañana', 'Tarde')),
  litros numeric(10, 2) NOT NULL CHECK (litros > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT producciones_animal_finca_fk
    FOREIGN KEY (finca_id, animal_id)
    REFERENCES public.animales (finca_id, id) ON DELETE CASCADE,
  CONSTRAINT producciones_fecha_ck
    CHECK (fecha <= CURRENT_DATE),
  CONSTRAINT producciones_turno_uk
    UNIQUE (finca_id, animal_id, fecha, turno)
);

CREATE TABLE public.vacunas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  finca_id uuid NOT NULL REFERENCES public.fincas (id) ON DELETE CASCADE,
  animal_id uuid NOT NULL,
  tipo text NOT NULL CHECK (btrim(tipo) <> ''),
  fecha_aplicacion date NOT NULL,
  proxima_fecha date,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT vacunas_animal_finca_fk
    FOREIGN KEY (finca_id, animal_id)
    REFERENCES public.animales (finca_id, id) ON DELETE CASCADE,
  CONSTRAINT vacunas_fecha_aplicacion_ck
    CHECK (fecha_aplicacion <= CURRENT_DATE),
  CONSTRAINT vacunas_proxima_fecha_ck
    CHECK (proxima_fecha IS NULL OR proxima_fecha >= fecha_aplicacion)
);

CREATE TABLE public.finanzas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  finca_id uuid NOT NULL REFERENCES public.fincas (id) ON DELETE CASCADE,
  fecha date NOT NULL,
  tipo text NOT NULL CHECK (tipo IN ('Ingreso', 'Gasto')),
  categoria text NOT NULL CHECK (btrim(categoria) <> ''),
  monto numeric(14, 2) NOT NULL CHECK (monto > 0),
  descripcion text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX animales_finca_nombre_idx
  ON public.animales (finca_id, nombre);
CREATE INDEX producciones_finca_fecha_idx
  ON public.producciones (finca_id, fecha);
CREATE INDEX producciones_finca_animal_fecha_idx
  ON public.producciones (finca_id, animal_id, fecha);
CREATE INDEX vacunas_finca_proxima_idx
  ON public.vacunas (finca_id, proxima_fecha);
CREATE INDEX vacunas_finca_animal_fecha_idx
  ON public.vacunas (finca_id, animal_id, fecha_aplicacion);
CREATE INDEX finanzas_finca_fecha_idx
  ON public.finanzas (finca_id, fecha);

CREATE OR REPLACE FUNCTION public.touch_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.touch_updated_at()
  FROM PUBLIC, anon, authenticated;

CREATE TRIGGER perfiles_touch_updated_at
  BEFORE UPDATE ON public.perfiles
  FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
CREATE TRIGGER fincas_touch_updated_at
  BEFORE UPDATE ON public.fincas
  FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
CREATE TRIGGER animales_touch_updated_at
  BEFORE UPDATE ON public.animales
  FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
CREATE TRIGGER producciones_touch_updated_at
  BEFORE UPDATE ON public.producciones
  FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
CREATE TRIGGER vacunas_touch_updated_at
  BEFORE UPDATE ON public.vacunas
  FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();
CREATE TRIGGER finanzas_touch_updated_at
  BEFORE UPDATE ON public.finanzas
  FOR EACH ROW EXECUTE FUNCTION public.touch_updated_at();

CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_nombre text;
  v_finca text;
BEGIN
  v_nombre := COALESCE(
    NULLIF(
      pg_catalog.btrim(
        CASE
          WHEN pg_catalog.jsonb_typeof(
            NEW.raw_user_meta_data -> 'nombre_completo'
          ) = 'string'
          THEN NEW.raw_user_meta_data ->> 'nombre_completo'
        END
      ),
      ''
    ),
    NULLIF(
      pg_catalog.btrim(
        pg_catalog.split_part(
          COALESCE(NEW.email, NEW.phone, 'Usuario'),
          '@',
          1
        )
      ),
      ''
    ),
    'Usuario'
  );
  v_finca := COALESCE(
    NULLIF(
      pg_catalog.btrim(
        CASE
          WHEN pg_catalog.jsonb_typeof(
            NEW.raw_user_meta_data -> 'finca_nombre'
          ) = 'string'
          THEN NEW.raw_user_meta_data ->> 'finca_nombre'
        END
      ),
      ''
    ),
    'Mi finca'
  );

  INSERT INTO public.perfiles (id, nombre_completo, correo)
  VALUES (NEW.id, v_nombre, NEW.email)
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.fincas (owner_user_id, nombre)
  VALUES (NEW.id, v_finca)
  ON CONFLICT (owner_user_id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_auth_user()
  FROM PUBLIC, anon, authenticated;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

INSERT INTO public.perfiles (id, nombre_completo, correo)
SELECT
  u.id,
  COALESCE(
    NULLIF(
      pg_catalog.btrim(
        CASE
          WHEN pg_catalog.jsonb_typeof(
            u.raw_user_meta_data -> 'nombre_completo'
          ) = 'string'
          THEN u.raw_user_meta_data ->> 'nombre_completo'
        END
      ),
      ''
    ),
    NULLIF(
      pg_catalog.btrim(
        pg_catalog.split_part(
          COALESCE(u.email, u.phone, 'Usuario'),
          '@',
          1
        )
      ),
      ''
    ),
    'Usuario'
  ),
  u.email
FROM auth.users AS u
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.fincas (owner_user_id, nombre)
SELECT
  u.id,
  COALESCE(
    NULLIF(
      pg_catalog.btrim(
        CASE
          WHEN pg_catalog.jsonb_typeof(
            u.raw_user_meta_data -> 'finca_nombre'
          ) = 'string'
          THEN u.raw_user_meta_data ->> 'finca_nombre'
        END
      ),
      ''
    ),
    'Mi finca'
  )
FROM auth.users AS u
ON CONFLICT (owner_user_id) DO NOTHING;

CREATE OR REPLACE FUNCTION public.current_user_finca_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT f.id
  FROM public.fincas AS f
  WHERE f.owner_user_id = (SELECT auth.uid())
$$;

REVOKE ALL ON FUNCTION public.current_user_finca_id() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.current_user_finca_id() TO authenticated;

ALTER TABLE public.perfiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fincas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.animales ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.producciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vacunas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.finanzas ENABLE ROW LEVEL SECURITY;

CREATE POLICY perfiles_select_own ON public.perfiles
  FOR SELECT TO authenticated
  USING (id = (SELECT auth.uid()));
CREATE POLICY perfiles_insert_deny ON public.perfiles
  FOR INSERT TO authenticated WITH CHECK (false);
CREATE POLICY perfiles_update_own ON public.perfiles
  FOR UPDATE TO authenticated
  USING (id = (SELECT auth.uid()))
  WITH CHECK (id = (SELECT auth.uid()));
CREATE POLICY perfiles_delete_deny ON public.perfiles
  FOR DELETE TO authenticated USING (false);

CREATE POLICY fincas_select_own ON public.fincas
  FOR SELECT TO authenticated
  USING (owner_user_id = (SELECT auth.uid()));
CREATE POLICY fincas_insert_deny ON public.fincas
  FOR INSERT TO authenticated WITH CHECK (false);
CREATE POLICY fincas_update_own ON public.fincas
  FOR UPDATE TO authenticated
  USING (owner_user_id = (SELECT auth.uid()))
  WITH CHECK (owner_user_id = (SELECT auth.uid()));
CREATE POLICY fincas_delete_deny ON public.fincas
  FOR DELETE TO authenticated USING (false);

CREATE POLICY animales_own_farm ON public.animales
  FOR ALL TO authenticated
  USING (finca_id = (SELECT public.current_user_finca_id()))
  WITH CHECK (finca_id = (SELECT public.current_user_finca_id()));
CREATE POLICY producciones_own_farm ON public.producciones
  FOR ALL TO authenticated
  USING (finca_id = (SELECT public.current_user_finca_id()))
  WITH CHECK (finca_id = (SELECT public.current_user_finca_id()));
CREATE POLICY vacunas_own_farm ON public.vacunas
  FOR ALL TO authenticated
  USING (finca_id = (SELECT public.current_user_finca_id()))
  WITH CHECK (finca_id = (SELECT public.current_user_finca_id()));
CREATE POLICY finanzas_own_farm ON public.finanzas
  FOR ALL TO authenticated
  USING (finca_id = (SELECT public.current_user_finca_id()))
  WITH CHECK (finca_id = (SELECT public.current_user_finca_id()));

REVOKE ALL ON TABLE
  public.perfiles,
  public.fincas,
  public.animales,
  public.producciones,
  public.vacunas,
  public.finanzas
FROM PUBLIC, anon, authenticated;

GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT ON public.perfiles, public.fincas TO authenticated;
GRANT UPDATE (nombre_completo, telefono)
  ON public.perfiles TO authenticated;
GRANT UPDATE (nombre, area_hectareas, direccion, municipio, departamento, pais)
  ON public.fincas TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE
  ON public.animales, public.producciones, public.vacunas, public.finanzas
  TO authenticated;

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
