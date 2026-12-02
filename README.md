# CRpro

Aplicación móvil Flutter para registrar, ejecutar y analizar rutinas de fuerza. Android-first, con Supabase como backend (Auth, Postgres, RLS y RPC) y Hive para la sesión activa y algunas cachés locales.

> Proyecto personal. No es una app de producción, no está publicada en Play Store y no incluye un APK firmado para distribución.

## Funcionalidades

- Autenticación con correo/contraseña y Google.
- Catálogo de ejercicios base (20) y ejercicios personalizados.
- Rutinas/plantillas con series, repeticiones, RIR y descanso por serie.
- Entrenamiento activo con tabla compacta, check por serie, temporizador de descanso, notificaciones y reordenamiento de ejercicios.
- Historial, récords, tonelaje, progreso por ejercicio y comparación con la sesión anterior.
- Roles cliente, coach y admin con RLS.
- Preferencia de unidad kg/lb.

## Stack

- Flutter 3.47 / Dart 3.13
- Riverpod, go_router
- Supabase (Auth, Postgres, RLS, RPC)
- Hive CE
- flutter_local_notifications
- `intl`, `uuid`

## Estructura

```text
lib/
  app/            # shell, router, theme, widgets globales
  core/           # configuración, errores, Result, utilidades
  features/
    auth/
    exercises/
    routines/
    workout/
    history/
    coach/
    admin/
    profile/
supabase/
  migrations/     # esquema, RLS, RPC y semilla
  verify/         # consultas de verificación
  README.md       # guía canónica del backend
docs/
  architecture.md
  specs/
    data-model.md
    env/
    sql/
  adr/
test/
integration_test/
```

## Quickstart

Requisitos: Flutter 3.47.9, un proyecto Supabase y, opcionalmente, Docker + Supabase CLI para un backend local.

1. Instala dependencias:

   ```powershell
   flutter pub get
   ```

2. Crea tu archivo de entorno a partir del ejemplo:

   ```powershell
   Copy-Item docs/specs/env/dev.example.json env/dev.json
   ```

   Rellena `SUPABASE_URL` y `SUPABASE_ANON_KEY` con los de **tu** proyecto. `env/` está ignorado por Git; no lo subas.

3. Aplica el esquema y la semilla siguiendo `supabase/README.md`.

4. Configura Auth:
   - Email habilitado.
   - Redirect URL: `crpro://auth-callback`.
   - Google OAuth es opcional; si no lo configuras, usa email/contraseña.

5. Ejecuta la app:

   ```powershell
   flutter run --flavor dev --dart-define-from-file=env/dev.json
   ```

6. Verifica:

   ```powershell
   flutter analyze
   flutter test
   dart run tool/rls_matrix.dart env/dev.json
   ```

## Supabase local

Para levantar todo en tu máquina, sigue la sección **Local** de `supabase/README.md`. En Android, el backend local es HTTP; el sistema bloquea cleartext por defecto. Para probarlo necesitas un túnel HTTPS o una configuración de red solo para debug. La app de producción usa HTTPS.

## Seguridad

- La `anon`/publishable key es pública por diseño; la protección real es **RLS**.
- La `service_role`/secret key nunca va en la app ni en el repositorio.
- No se commitean `env/`, keystores, `key.properties` ni `google-services.json`.
- Para reportar una vulnerabilidad, usa el reporte privado indicado en `SECURITY.md`.

## Limitaciones

- Solo Android; no hay proyecto iOS en este repositorio.
- El modo offline es parcial: la home y el catálogo tienen caché, y la sesión activa se guarda localmente, pero finalizar un entrenamiento requiere Supabase. No hay cola de sincronización todavía.
- La build release usa la firma debug; no es apta para producción ni para Play Store.
- No se publica un APK en Releases.

## Licencia

El código se publica bajo **MIT**. Las fuentes, el logo de CRpro y la marca G de Google tienen avisos aparte en `THIRD_PARTY_NOTICES.md` y no quedan cubiertos por la licencia MIT.

## Desarrollo con IA

Este proyecto se desarrolló con asistencia de IA. Los cambios se revisan con `flutter analyze`, tests automatizados y pruebas manuales en dispositivo; las decisiones de arquitectura y seguridad están documentadas en `docs/adr/` y `docs/architecture.md`.
