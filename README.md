# Ganadero Control — Guía para Colaboradores

## Descripción
App Flutter para gestión ganadera: animales, producción de leche, vacunas,
finanzas y reportes PDF. La aplicación usa Supabase como backend; la arquitectura
se organiza con repositorios, casos de uso, Provider y GoRouter.

---

## Requisitos
- Flutter y Dart compatibles con las restricciones de `pubspec.yaml` (Dart 3.13.7 o superior dentro del rango admitido)
- Android Studio / VS Code
- Dispositivo Android o Chrome/Edge para web
- Acceso a un proyecto Supabase autorizado para el entorno de trabajo

---

## Configuración Inicial

### 1. Clonar e instalar dependencias
```bash
git clone https://github.com/melana80/GanaderoControl.git
cd GanaderoControl
```

Si `pubspec.yaml` está dentro de `flutter_app/`, entra a esa carpeta. Ejecuta
los comandos de Flutter desde la carpeta que contiene `pubspec.yaml`:

```bash
flutter pub get
```

### 2. Credenciales Supabase (obligatorio)
Crear localmente `supabase.local.json` en la raíz de `flutter_app/`:
```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_<public-key>"
}
```
El archivo está excluido de Git. Sustituye los marcadores por los valores del
proyecto autorizado. No incluyas `service_role`, `sb_secret_` ni otros
secretos; nunca los pongas en Flutter.

### 3. Verificar configuración
```bash
flutter run --dart-define-from-file=supabase.local.json
```
Selecciona el dispositivo si Flutter lo solicita. Debe imprimir en consola:
```
supabase.supabase_flutter: INFO: ***** Supabase init completed *****
```

---

## Ejecutar la App

### VS Code (recomendado)
1. Abre `flutter_app/` en VS Code
2. Abre **Run and Debug** y selecciona **Ganadero Control**
3. La configuración `.vscode/launch.json` pasa `--dart-define-from-file=supabase.local.json`
4. Selecciona el dispositivo Android o Chrome y pulsa **F5**

Para crear el APK que instalarás en otros dispositivos, abre la paleta de
comandos de VS Code, ejecuta **Tasks: Run Task** y selecciona
**Build Android APK (release, Supabase config)**. El archivo resultante está en
`build/app/outputs/flutter-apk/app-release.apk`. La configuración se incorpora
durante la compilación; no copies `supabase.local.json` al dispositivo.

En Android Studio, usa la configuración Flutter **main.dart**, que también pasa
el archivo local.

### Terminal
```powershell
# Android (elige el ID mostrado por `flutter devices`)
flutter devices
flutter run --dart-define-from-file=supabase.local.json -d "ID_DEL_DISPOSITIVO"

# Web (Chrome)
flutter run --dart-define-from-file=supabase.local.json -d chrome

# Windows
flutter run --dart-define-from-file=supabase.local.json -d windows
```

> **Importante:** usa siempre `--dart-define-from-file=supabase.local.json` o
> el perfil de lanzamiento indicado. Sin las variables la app mostrará un error
> de configuración en vez de abrir el login.

---

## Primer uso

La app muestra el login si no hay una sesión guardada. Registra cuentas solo
en un entorno de prueba autorizado y con credenciales desechables. El
formulario envía correo, contraseña, nombre completo y nombre de finca a
Supabase Auth. Cuando la migración esté aplicada, su trigger creará el perfil
y la finca asociados.

No hay cuentas ni contraseñas de prueba compartidas en este repositorio. No
crees usuarios ni ejecutes pruebas funcionales contra PRODUCCIÓN sin
autorización explícita. La confirmación de correo depende de la configuración
de Auth del proyecto.

---

## Flujo de Trabajo Básico

| Pantalla | Funcionalidad |
|----------|---------------|
| **Dashboard** | Resumen: animales activos, leche hoy, vacunas pendientes, balance mes, gráfico 7 días, exportar PDF |
| **Animales** | Listar, crear, editar, ver detalle, foto, estado reproductivo |
| **Leche (Producción)** | Registrar ordeño mañana/tarde por animal, histórico |
| **Vacunas** | Registrar aplicación, próxima fecha, alertas |
| **Finanzas** | Ingresos/gastos por categoría, balance mensual |

---

## Arquitectura Clave

```
lib/
├── main.dart                 # Arranque, inicialización Supabase y estado de carga
├── app.dart                  # App widget, routing, providers globales
├── core/
│   ├── supabase/supabase_config.dart   # Validación env vars
│   └── theme/                        # AppTheme, AppColors
├── controllers/            # ChangeNotifiers (estado UI + lógica)
├── data/
│   ├── repositories/       # Implementaciones Supabase (Auth, Animal, Produccion, etc)
│   ├── storage/            # AnimalPhotoStorage (bucket animal-photos)
│   └── local/              # SQLite legacy (no usar para datos nuevos)
├── domain/usecases.dart    # Casos de uso (RegistrarAnimal, etc)
├── models/                 # Entidades (Animal, Produccion, Vacuna, Finanza, Finca)
├── screens/                # Pantallas (Auth, Dashboard, Animales, etc)
└── widgets/                # Componentes reutilizables
```

---

## Base de Datos (Supabase)

### Tablas definidas por la migración (esquema `public`)

Estas tablas describen el esquema esperado; su existencia en el proyecto
remoto no está confirmada.

| Tabla | Descripción |
|-------|-------------|
| `perfiles` | Datos del usuario (1:1 con `auth.users`) |
| `fincas` | Una finca por usuario (owner_user_id) |
| `animales` | Animales de la finca (FK finca_id) |
| `producciones` | Registros de leche (FK finca_id, animal_id) |
| `vacunas` | Vacunas aplicadas (FK finca_id, animal_id) |
| `finanzas` | Ingresos/gastos (FK finca_id) |

### Seguridad
- La migración define RLS y políticas de aislamiento por finca mediante
  `current_user_finca_id()`.
- La migración define acceso limitado para `authenticated` y un bucket privado
  `animal-photos` con políticas por finca/animal.
- Estos controles remotos aún no están verificados; consulta
  [`supabase/README.md`](supabase/README.md) antes de cualquier prueba.

### Trigger Auth
La migración define `on_auth_user_created` para que, al registrarse un usuario
en Auth, cree:
- `perfiles` (nombre_completo, correo desde metadata/email)
- `fincas` (nombre desde metadata o "Mi finca")

---

## Migraciones

Al 3 de diciembre de 2026, la migración inicial
`supabase/migrations/20261202195000_initial_schema.sql` **no está confirmada
como aplicada**. El preflight del proyecto GanaderoControl de PRODUCCIÓN sigue
incompleto y la migración permanece congelada. No la ejecutes, no uses
`supabase db push` y no crees cuentas de prueba en producción sin completar
las comprobaciones de solo lectura y recibir autorización expresa.

El SHA-256 esperado del archivo congelado es
`5C8E4A0270813662CD56C8B4C757D41D2AD40014E0678E917B0A9615FB694920`.
Para el estado, el alcance y las comprobaciones pendientes, consulta
[`supabase/README.md`](supabase/README.md).

Para cambios futuros, crea una migración nueva y valídala en un entorno de
pruebas autorizado. No alteres esta migración inicial ni la apliques en
producción sin aprobación explícita.

---

## Comandos Útiles

```bash
# Ver dispositivos
flutter devices

# Limpiar build
flutter clean
flutter pub get

# Build APK debug
flutter build apk --debug --dart-define-from-file=supabase.local.json

# Build APK release
flutter build apk --release --dart-define-from-file=supabase.local.json

# Pruebas locales sin acceso remoto
flutter test test/widget_test.dart test/supabase_config_test.dart test/supabase_infrastructure_test.dart

# Lint
flutter analyze
```

`test/supabase_rls_integration_test.dart` realiza operaciones CRUD y de
Storage para comprobar el aislamiento entre dos cuentas. Ejecútala únicamente
contra un proyecto de pruebas dedicado, con cuentas desechables y autorización
explícita; nunca contra PRODUCCIÓN. Consulta
[`supabase/README.md`](supabase/README.md) para sus requisitos.

---

## Solución de Problemas

| Problema | Solución |
|----------|----------|
| `SUPABASE_URL no está definida en esta compilación` | Compila con el perfil **Ganadero Control** o la tarea **Build Android APK (release, Supabase config)**; si usas la terminal, añade `--dart-define-from-file=supabase.local.json`. Una app ya instalada debe volver a compilarse e instalarse. |
| `Configura SUPABASE_URL con HTTPS` | Confirma que `supabase.local.json` existe al compilar y contiene la URL HTTPS del proyecto Supabase. No uses `localhost` para conectarte desde otro dispositivo. |
| Se queda cargando más de 12 segundos | Revisa la conexión y la salida de depuración. La app muestra un aviso mientras espera la inicialización de Supabase. |
| No permite iniciar sesión | Confirma que la cuenta pertenece al proyecto seleccionado y revisa el mensaje de Auth. No guardes ni compartas contraseñas en logs o comandos. |
| Error de tabla o de RLS | El esquema y las políticas remotas no están confirmados como instalados. No intentes corregirlo con escrituras ni ejecutes la migración sin completar el preflight y recibir autorización. |

---

## Configuración y seguridad

- `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` se configuran localmente en
  `supabase.local.json`. La publishable key está diseñada para el cliente; no
  sustituye las políticas RLS.
- `SUPABASE_SECRET_KEY`, `service_role`, contraseñas y tokens no deben incluirse
  en Flutter, en este README ni en Git.
- Antes de publicar cambios, revisa `git status` y la lista de archivos
  preparados para confirmar que `supabase.local.json` y `supabase.txt` no se
  incluyan.

---

## Contacto / Soporte
- Revisar issues en el repo
- Logs: Debug Console (VS Code) o `flutter run -v`
- Supabase Dashboard: Logs → Auth / Database / Storage para errores backend