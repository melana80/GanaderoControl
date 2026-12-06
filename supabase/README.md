## Supabase setup

The base migration in `migrations/20261202195000_initial_schema_public_only.sql` was applied to the empty `puebas` test project on 2026-12-06. Production was not modified. The private `animal-photos` bucket and its authenticated owner policy were configured through the Storage UI in `puebas` (10 MB, JPEG/PNG/WebP). The migration file is for fresh environments; do not apply it on `puebas`, where the matching policy already exists.

## Flutter configuration

`supabase.local.json` is generated from `supabase.txt` with only
`SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. The local JSON and source
configuration are ignored by `.gitignore`; the `SUPABASE_SECRET_KEY` is never
copied into Flutter or used by the app.

From the repository root, run:

```powershell
flutter run --dart-define-from-file=supabase.local.json
```

The Android Studio `main.dart` run configuration uses the same local file
automatically. If it is missing, create it locally with only
`SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`; do not add secret keys.
In VS Code, select the `Ganadero Control` launch configuration from Run and
Debug to pass the same file.

The app validates both values at startup. Never use a secret or `service_role`
key as `SUPABASE_PUBLISHABLE_KEY`.

## Cloud test status

The base tables, trigger, grants and row-level security migration has been applied to the empty puebas test project. Production was not changed. The private animal-photos bucket and authenticated owner policy are configured in the Storage UI. Upload/download behavior and two-account RLS isolation still need end-to-end verification with disposable test accounts.

The application uses Supabase Auth and remote repositories; business data is not saved to SQLite for offline use. Keep supabase.local.json local and never use a secret or service-role key in the Flutter app.

## Auth, finca y fotografías

El registro en Flutter solo envía `nombre_completo` y `finca_nombre` como
metadatos de Supabase Auth. No inserta filas en `perfiles` ni `fincas`: el
trigger `on_auth_user_created` crea ambas después de registrar la cuenta. La
aplicación obtiene los datos de la finca activa consultando `fincas` sin enviar
un UID; RLS limita la respuesta al usuario autenticado. El ID usado al crear
registros se obtiene de la sesión mediante `current_user_finca_id()`.

Las fotografías usan exclusivamente el bucket privado `animal-photos`, que
crea la migración. Cada objeto sigue el formato
`<finca_id>/<animal_id>/<filename>`. Flutter deriva la finca de la sesión,
sube archivos con el SDK autenticado, usa URLs firmadas de una hora y no
solicita URLs públicas. El selector mantiene la copia local en el directorio
temporal mientras se carga; la referencia persistida en el animal es la ruta
del objeto remoto.

## Manual SQL Editor setup

1. Prefer a Supabase project dedicated to Ganadero Control, preferably
   **test/development**, with no unrelated users or data. The migration
   provisions a profile and finca for every existing Auth user in that
   project. Do not run it in a shared project unless every existing Auth user
   and every affected object has been reviewed and explicitly approved.
2. Open **SQL Editor**, create a new query, and paste the complete contents of
   `migrations/20261202195000_initial_schema_public_only.sql`.
3. Review the target project and query, then execute the complete script once
   as one SQL Editor execution. `BEGIN`/`COMMIT` make its DDL and data changes
   transactional; do not split the script across executions or rerun it after
   a successful commit.
4. In **Authentication → Providers**, enable Email/password. Set email
   confirmation and redirect URLs to match the testing/deployment environment.
5. Register two test accounts through the Flutter login/register routes. The
   Auth trigger creates one profile and one finca for each account.
6. Verify account A and account B separately: each sees only its own records;
   inserts/updates with the other finca UUID fail; an animal UUID from the
   other finca fails the composite foreign key; and Storage upload/download/
   delete for the other finca or animal is denied.

The automated two-account check is in
`test/supabase_rls_integration_test.dart`. Set these environment variables to
two confirmed, disposable test accounts, then run from `flutter_app`:

```powershell
$env:RLS_USER_A_EMAIL = 'test-a@example.com'
$env:RLS_USER_A_PASSWORD = '<test-account-password>'
$env:RLS_USER_B_EMAIL = 'test-b@example.com'
$env:RLS_USER_B_PASSWORD = '<test-account-password>'
flutter test test/supabase_rls_integration_test.dart `
  --dart-define-from-file=supabase.local.json
```

The test uses only the publishable key. It creates and removes a uniquely
named animal and a temporary photo in account A's finca. Do not point it at
production accounts or data. It also attempts to change an animal owned by B
to A's `finca_id`, requires PostgreSQL to reject the update with SQLSTATE
`42501`, and verifies that the animal retains B's original `finca_id`.

## Database validation rules

The schema defaults each new finca to Ecuador (`pais = 'Ecuador'`) and USD
(`moneda = 'USD'`). Animal birth dates, milk-production dates, and vaccine
application dates cannot be in the future relative to PostgreSQL's
`CURRENT_DATE`. A production record must contain more than zero liters.
`proxima_fecha` is optional, but when supplied it cannot precede
`fecha_aplicacion`; it may be a future date.

Production and vaccination records keep their composite foreign keys
`(finca_id, animal_id)` to `animales (finca_id, id)`. The Storage policies
also require the path format `<finca_id>/<animal_id>/<filename>` and verify
that the animal belongs to the authenticated user's finca for reads, uploads,
updates, and deletes.

The base migration was applied to the empty `puebas` test project on 2026-12-06. Production was not modified. The Storage bucket and policy were installed through the Storage UI in `puebas`; the migration is retained for fresh environments.

## Execution failure and recovery

The migration is intentionally one-time and is not safe to rerun over existing
objects. Its statements are enclosed in one PostgreSQL transaction. If any
statement fails before `COMMIT`, PostgreSQL marks the transaction as failed;
the changes from that transaction are not committed. If the SQL Editor still
has that transaction open, roll it back in the same session or close the
session before doing anything else. Do not assume the script rolled back
without checking the execution result and database state.

After an error:

1. Stop; save the complete error and note whether the editor reported a
   successful `COMMIT`.
2. Do not rerun the migration immediately. Use the read-only checks below to
   inspect the expected objects. Confirm the target project is the dedicated
   Ganadero Control project and check for pre-existing objects or data.
3. A retry is appropriate only if the failed transaction is confirmed rolled
   back, none of the migration's objects or side effects remain, and the
   migration has not previously committed. Run the whole file once, in one
   execution.
4. If any expected object exists after a failed execution, if the transaction
   outcome is unclear, or if the migration previously ran without this
   transaction wrapper, stop and request a manual database review. Compare
   object definitions and existing profile/finca rows with the migration
   before deciding how to continue. Do not drop objects, delete rows, or
   manually rerun individual statements without explicit authorization.
5. If `COMMIT` succeeded, the migration is applied; do not retry it. Continue
   with the post-migration checks and account tests.

### Read-only checks for objects created

Run these `SELECT` queries in the SQL Editor only for inspection. An absent
row means the named object was not found; an existing object is not proof by
itself that its definition matches this migration.

**Tables**

```sql
SELECT expected.table_name,
       to_regclass('public.' || expected.table_name) AS relation
FROM (VALUES
  ('perfiles'), ('fincas'), ('animales'),
  ('producciones'), ('vacunas'), ('finanzas')
) AS expected(table_name);
```

**Functions**

```sql
SELECT n.nspname AS schema_name,
       p.proname AS function_name,
       pg_get_function_identity_arguments(p.oid) AS arguments
FROM pg_proc AS p
JOIN pg_namespace AS n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'touch_updated_at', 'handle_new_auth_user', 'current_user_finca_id'
  )
ORDER BY p.proname;
```

**Triggers**

```sql
SELECT n.nspname AS schema_name,
       c.relname AS table_name,
       t.tgname AS trigger_name
FROM pg_trigger AS t
JOIN pg_class AS c ON c.oid = t.tgrelid
JOIN pg_namespace AS n ON n.oid = c.relnamespace
WHERE NOT t.tgisinternal
  AND t.tgname IN (
    'perfiles_touch_updated_at', 'fincas_touch_updated_at',
    'animales_touch_updated_at', 'producciones_touch_updated_at',
    'vacunas_touch_updated_at', 'finanzas_touch_updated_at',
    'on_auth_user_created'
  )
ORDER BY n.nspname, c.relname, t.tgname;
```

**RLS policies**

```sql
SELECT schemaname, tablename, policyname, cmd
FROM pg_policies
WHERE (schemaname = 'public' AND tablename IN (
         'perfiles', 'fincas', 'animales',
         'producciones', 'vacunas', 'finanzas'
       ))
   OR (schemaname = 'storage' AND tablename = 'objects'
       AND policyname LIKE 'animal_photos_%')
ORDER BY schemaname, tablename, policyname;
```

**Storage bucket**

```sql
SELECT id, name, public, file_size_limit, allowed_mime_types
FROM storage.buckets
WHERE id = 'animal-photos';
```

If these queries show only some expected objects, do not infer that rerunning
is safe. Preserve the state and have the definitions and any profiles/fincas
created for existing Auth users reviewed before authorizing a recovery.

## Estados de datos y errores

Las pantallas de negocio consultan PostgreSQL mediante los repositorios
Supabase. Cada consulta distingue carga, datos recibidos y listas vacías; un
fallo de red, permisos, validación o sesión se presenta con un mensaje
comprensible y opción de reintento donde se consulta una lista. Un error no se
convierte en una lista vacía ni en datos de ejemplo. El dashboard muestra un
estado vacío explícito solo cuando todas las consultas se completan y no hay
registros.

Las escrituras de negocio se envían directamente a Supabase; no se guardan
localmente para sincronizarlas después. La sesión expirada requiere iniciar
sesión nuevamente. El acceso a las consultas y escrituras continúa sujeto a
Auth y a las políticas RLS.

## Código SQLite conservado para transición

SQLite no es una fuente de datos activa de la aplicación y no debe usarse para
consultar ni guardar nuevas operaciones de negocio. El código que queda
obsoleto para ejecución normal es:

- `lib/data/local/app_database.dart`: crea el esquema local SQLite y, si se
  invoca, inicializa la base con datos de demostración.
- `lib/data/local/seed_data.dart`: genera animales y movimientos ficticios para
  la antigua base de demostración.
- `toSqliteMap` y `fromSqliteMap` en los modelos de animales, producción,
  vacunas y finanzas: conversores que solo necesita el código local legado.
- La prueba de conversión SQLite en `test/widget_test.dart`.

Los repositorios activos de animales, producción, vacunas y finanzas usan
Supabase; no importan `AppDatabase` ni `SeedData`. Los archivos locales y la
dependencia `sqflite` se conservan temporalmente para no borrar código ni datos
sin autorización. No instancies `AppDatabase` ni invoques `SeedData.poblar`.
No se eliminan bases SQLite existentes, no se implementa modo offline y no hay
sincronización diferida. La importación de datos SQLite, si se autoriza, será
una operación de transición controlada, no una función permanente de la app.