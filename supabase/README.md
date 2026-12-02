# Supabase — CRpro

Guía canónica para levantar el backend de CRpro en un proyecto Supabase propio. El repositorio no incluye credenciales ni apunta a un proyecto concreto.

## Contenido

| Ruta | Uso |
|---|---|
| `migrations/` | Migraciones listas para Supabase CLI, en orden |
| `verify/001_schema_checks.sql` | Tablas, RLS, políticas, funciones, triggers y semilla |
| `verify/002_redesign_core.sql` | Meta semanal, cierre v2 y mejores marcas |
| `verify/003_progress.sql` | RPC de comparación de progreso |
| `sync-migrations.ps1` | Regenera `migrations/` desde `docs/specs/sql/` |

La fuente canónica del SQL es `docs/specs/sql/`. Si cambias el esquema, ejecuta `.\supabase\sync-migrations.ps1` y no edites `migrations/` a mano.

## Opción A — SQL Editor

1. Crea un proyecto en Supabase y copia su URL y su `anon`/publishable key.
2. Abre **SQL Editor > New query**.
3. Ejecuta **en orden** los archivos de `supabase/migrations/`, esperando el éxito de cada uno:

   | # | Archivo |
   |---|---|
   | 1 | `20261106000001_extensions_enums.sql` |
   | 2 | `20261106000002_tables.sql` |
   | 3 | `20261106000003_functions_triggers_views.sql` |
   | 4 | `20261106000004_rls.sql` |
   | 5 | `20261106000005_rpcs_core.sql` |
   | 6 | `20261106000006_rpcs_admin.sql` |
   | 7 | `20261106000007_seed.sql` |
   | 8 | `20261106000008_get_my_profile.sql` |
   | 9 | `20261120000009_fix_exercises_returning.sql` |
   | 10 | `20261128000010_redesign_core.sql` |
   | 11 | `20261129000011_progress.sql` |
   | 12 | `20261202000012_popular_exercises.sql` |

4. Ejecuta `verify/001_schema_checks.sql`, `verify/002_redesign_core.sql` y `verify/003_progress.sql`. El resumen debe mostrar `OK` en todas las filas.
5. Configura Auth:
   - **Providers > Email**: habilitado.
   - **URL Configuration > Redirect URLs**: `crpro://auth-callback`.
   - Para desarrollo puedes desactivar la confirmación de correo; en producción déjala activa.
6. Crea el primer usuario en **Authentication > Users**. El trigger `on_auth_user_created` crea su fila en `public.users`.
7. Si quieres un admin, promuévelo desde SQL Editor:

   ```sql
   update public.users
   set role = 'admin'
   where email = 'tu-correo@ejemplo.com';
   ```

8. Copia `docs/specs/env/dev.example.json` a `env/dev.json` y rellena `SUPABASE_URL` y `SUPABASE_ANON_KEY`.
9. Ejecuta:

   ```powershell
   flutter run --flavor dev --dart-define-from-file=env/dev.json
   ```

## Opción B — CLI contra un proyecto cloud

```powershell
npm install -g supabase
supabase login
supabase link --project-ref <PROJECT_REF>
supabase db push
```

`db push` aplica las migraciones en orden de timestamp. La semilla va incluida como `20261106000007_seed.sql`; no hay un `seed.sql` separado.

## Opción C — Supabase local con Docker

Requiere Docker y la CLI de Supabase.

```powershell
supabase init
supabase start
supabase db reset
supabase status
```

`supabase start` imprime la URL local (`http://127.0.0.1:54321`), la base (`54322`), Studio (`54323`) y las claves locales. Crea un `env/local.json` temporal con la URL y la publishable/anon key local; no lo subas al repo.

Notas para Android:

- Emulador: usa `http://10.0.2.2:54321` como `SUPABASE_URL`.
- Teléfono físico por USB: `adb reverse tcp:54321 tcp:54321` y usa `http://127.0.0.1:54321`.
- Android bloquea HTTP sin cifrar por defecto. Para probar local necesitas un túnel HTTPS o una configuración de red **solo para debug**. No añadas cleartext a la build de producción.
- La app de producción usa HTTPS.

## Verificación mínima

Al terminar deben cumplirse:

- [ ] 8 tablas de negocio con RLS activo.
- [ ] 32 políticas (incluidas las 8 `require_active_user`).
- [ ] Funciones de negocio con `security definer` y `search_path` fijo.
- [ ] Triggers `users_set_updated_at`, `exercises_set_updated_at`,
      `routine_templates_set_updated_at`, `on_auth_user_created`,
      `users_guard_privileges` y `coach_clients_validate`.
- [ ] Vista `coach_client_overview`.
- [ ] 44 ejercicios base activos (20 base + 24 populares).
- [ ] `anon` sin permisos sobre tablas de `public`.
- [ ] `authenticated` solo con `SELECT` en `workout_sessions` y `workout_logs`.

## Matriz RLS automatizada

Con el esquema aplicado y un `env/dev.json` (o `env/local.json`) configurado:

```powershell
dart run tool/rls_matrix.dart env/dev.json
```

Crea dos cuentas de prueba, comprueba aislamiento de perfiles, ejercicios, plantillas, sesiones, logs, ghost data e idempotencia del cierre. No imprime contraseñas ni tokens. Al terminar, borra las cuentas `crpro.rls.*` desde **Authentication > Users** o con el SQL de limpieza que imprime el script.

## Seguridad

- La `anon`/publishable key es pública por diseño; la seguridad depende de RLS y de los grants.
- La `service_role`/secret key nunca va en la app, en el repo ni en un cliente.
- No subas `env/dev.json`, `env/local.json`, keystores ni `google-services.json`.
- Revisa los `security definer` y las políticas antes de exponer el backend a usuarios reales.
