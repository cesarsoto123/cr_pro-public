# RF-07 — Notificaciones en background

> Requisito: RF-07 · RNF-01, RNF-02 · Historias: HU-U01 · Sprint: 3 · Estado: **Aprobada**
> Dependencias: RF-06 (timer), ADR-004, configuración nativa Android/iOS.

## 1. Objetivo

Avisar al usuario con sonido y vibración cuando termina el descanso, aunque la pantalla esté bloqueada o la app esté en segundo plano, con un plan de respaldo si el sistema operativo restringe la entrega.

## 2. Alcance

- Permiso de notificaciones en Android 13+ y iOS.
- Canal de notificaciones Android con importancia alta.
- Programación local de la notificación al iniciar el descanso.
- Cancelación al desmarcar la serie, descartar la sesión o iniciar otro descanso.
- Sonido y vibración.
- Fallback in-app al volver al foreground si la notificación no se entregó.
- Tap en la notificación abre la sesión activa.

## 3. Comportamiento

1. Al primer uso del entrenamiento, se solicitan permisos de notificación con un mensaje contextual.
2. Si el usuario concede el permiso, se programa una notificación local para `restEndsAtMs`.
3. La notificación usa un ID determinista por sesión/ejercicio/serie.
4. Al terminar el descanso, el SO entrega la notificación con sonido y vibración.
5. Si el usuario desmarca la serie o descarta la sesión, se cancela la notificación.
6. Si el usuario ajusta ±30 s, se reprograma la notificación con el nuevo `restEndsAtMs`.
7. Si el permiso está denegado, la app funciona igual y muestra el aviso in-app al volver al foreground.
8. Si el SO retrasa la alarma (ahorro de energía), al volver al foreground se reconcilia y se muestra el estado correcto.
9. Al tocar la notificación, se abre la app en la sesión activa.

## 4. Reglas de negocio

- Nunca se programa una notificación sin un `restEndsAtMs` válido en el futuro.
- Las notificaciones son locales; no se usan servidores ni push.
- Un solo descanso activo implica una sola notificación activa como máximo.
- La cancelación es obligatoria antes de programar otra para evitar duplicados.
- En iOS, si el usuario deniega el permiso, no se insiste en cada serie; se muestra una opción en ajustes.
- En Android 12+, se declara el permiso de alarmas exactas si la política de la app lo permite; si no, se usa `inexact` y se documenta el posible retraso.
- El contenido de la notificación no incluye datos sensibles más allá del nombre del ejercicio.

## 5. Contratos

- Plugin: `flutter_local_notifications` (versión a fijar en Fase 0).
- Canales Android:
  - `rest_timer_bell_v1` (importancia alta, campana de boxeo, vibración).
  - `rest_countdown_alert_v3` (aviso 3-2-1 con campana y tres pulsos).
  - `rest_timer_silent` (opcional, para futuras preferencias).
- Payload: `{"type":"rest_timer","sessionId":"...","exerciseId":"...","setNumber":1}`.
- ID: entero determinista de 32 bits derivado de `sessionId/exerciseId/setNumber`.
- Permisos Android: `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM`, `VIBRATE`.
- Permisos iOS: `UNUserNotificationCenter` (alert, sound, badge).

## 6. Criterios de aceptación

- **Dado que** el usuario concede permisos y completa una serie, **cuando** termina el descanso con la pantalla bloqueada, **entonces** recibe una notificación con sonido y vibración.
- **Dado que** el usuario está en la app durante el descanso, **cuando** llega a cero, **entonces** recibe la campana de boxeo y la UI muestra el estado correcto.
- **Dado que** el usuario desmarca la serie, **cuando** se cancela el descanso, **entonces** la notificación no se entrega.
- **Dado que** el usuario ajusta +30 s, **cuando** se reprograma, **entonces** la notificación se entrega a la nueva hora.
- **Dado que** el permiso está denegado, **cuando** el descanso termina en background, **entonces** al volver al foreground se muestra el fallback in-app.
- **Dado que** el usuario toca la notificación, **cuando** se abre la app, **entonces** se muestra la sesión activa.
- **Dado que** el usuario descarta la sesión, **cuando** se purga el snapshot, **entonces** no quedan notificaciones programadas.

## 7. Fuera de alcance

- Push notifications remotas.
- Notificaciones de recordatorios de entrenamiento o rachas.
- Sonidos personalizados y configuración avanzada por usuario.
- Wearables y notificaciones en reloj.

## 8. Pruebas requeridas

| Nivel | Caso |
|---|---|
| Unitario | Cálculo de ID determinista, payload y reprogramación |
| Unitario | Cancelación y no programación en el pasado |
| Widget | Solicitud de permiso y mensaje de fallback |
| Manual Android | Pantalla bloqueada, ahorro de energía, Android 13+ y 14+ |
| Manual iOS | Pantalla bloqueada, modo silencioso, permiso denegado |
| Integración | Marcar serie → background → notificación → tap → sesión |

## 9. Riesgos

- Restricciones de alarmas exactas en Android 12+ y políticas de fabricantes (Xiaomi, Huawei, Samsung).
- Ahorro de energía que retrasa la entrega.
- Permiso denegado o revocado.
- Diferencias de sonido/vibración entre dispositivos.

Mitigación: pruebas en dispositivos reales, fallback in-app, checklist de configuración y plan B documentado.

## 10. Preguntas abiertas

- ¿Se debe usar alarma exacta o inexacta? **Decisión:** exacta si el permiso está disponible; si no, inexacta con fallback.
- ¿Se notifica también al terminar el entrenamiento? **Supuesto:** no en el MVP.

## 11. Trazabilidad

- Requisitos: RF-07, RNF-01, RNF-02.
- Tareas: `docs/tasks/sprint-3.md`.
- Evidencia: `docs/verification/sprint-3.md`.
- ADRs: ADR-004.

## 12. Extensión: tarjeta en pantalla bloqueada y avisos 3-2-1

Los bloques 2 y 3 amplían este requisito:

- Una notificación fija muestra el entrenamiento, el cronómetro nativo y la
  siguiente serie, con la acción **Completar serie**.
- La acción se ejecuta en un isolate de background aunque la app esté cerrada;
  completa la siguiente serie solo si tiene repeticiones, inicia el descanso y
  actualiza la tarjeta.
- Durante el descanso se muestra una tarjeta con cuenta regresiva.
- Tres segundos antes del final se emite un aviso único con una campana de tres
  tonos y un patrón de tres vibraciones (3-2-1), con la app abierta o bloqueada;
  al llegar a cero suena una campana de boxeo en “Descanso completado”.
- Los recursos de audio se protegen con `android/app/src/main/res/raw/keep.xml`
  para que el resource shrinker del build de release no los elimine.
- La sesión activa se comparte con `IsolatedHive` para que la app y el isolate de
  la notificación no bloqueen la caja Hive.
- Android requiere `ActionBroadcastReceiver` en el manifest para entregar la
  acción.

Los límites conocidos (acciones ocultas por el fabricante en la pantalla
bloqueada, alarmas exactas restringidas y ausencia de servicio en primer plano)
están documentados en el diseño de los bloques 2 y 3.
