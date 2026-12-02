# Variables de entorno

Estos archivos son **ejemplos sin secretos**. En Fase 0 se copian a `env/dev.json` y `env/prod.json` (ignorados por git) o se pasan con `--dart-define-from-file`.

| Archivo | Uso |
|---|---|
| `dev.example.json` | Plantilla para desarrollo |
| `prod.example.json` | Plantilla para producción |

Reglas:

- Nunca commitear claves reales.
- La `service_role` no se usa en la app.
- Las claves de Google se configuran también en Supabase Auth y en Google Cloud.
- `AUTH_REDIRECT_URL` debe coincidir con la URL permitida en Supabase.
