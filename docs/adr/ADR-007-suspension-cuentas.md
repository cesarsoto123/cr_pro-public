# ADR-007 — Suspensión de cuentas

- Estado: **Aceptada con limitación documentada**
- Fecha: 06/11/2026
- Decisores: usuario + equipo de desarrollo

## Contexto

HU-A02 pide que al suspender una cuenta “sus tokens JWT sean revocados y pierda el acceso”. Supabase no revoca access tokens JWT ya emitidos de forma nativa; solo permite invalidar refresh tokens/sesiones con la Admin API. Un access token sigue siendo válido hasta su expiración.

## Decisión

- Añadir `users.is_active` y una política RLS restrictiva `require_active_user` en todas las tablas.
- Los helpers y RPC verifican `is_active_user()`; un usuario suspendido no puede leer ni escribir datos, aunque su access token siga vigente.
- La app consulta el perfil al iniciar y al volver del background; si `is_active = false`, cierra la sesión y muestra “Cuenta suspendida”.
- Configurar una expiración de JWT corta (recomendado: 15 minutos) para reducir la ventana residual.
- Opcional (post-MVP o tarea del Sprint 5): Edge Function con `service_role` que llame a `auth.admin.signOut(userId, 'global')` al suspender, para invalidar refresh tokens.
- Documentar la limitación en la UI de Admin y en la verificación del sprint.

## Consecuencias

### Positivas

- El acceso a datos se corta de inmediato a nivel de base.
- No se depende de una revocación nativa inexistente.
- La estrategia es compatible con RLS y con el modelo actual.

### Negativas / riesgos

- Ventana residual de hasta la expiración del access token para endpoints que no usen RLS (no aplica a las tablas del MVP).
- La revocación de refresh tokens requiere una función server-side.

## Alternativas consideradas

- **Solo `auth.admin.signOut`:** no invalida access tokens; insuficiente.
- **Lista negra de JWT:** requiere infraestructura adicional; descartada.
- **Borrar al usuario:** destruye historial y complica la auditoría; descartado.

## Referencias

- `docs/architecture.md`
- `docs/specs/data-model.md`
