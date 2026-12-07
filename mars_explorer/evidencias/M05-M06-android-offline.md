# M05/M06 — prueba real en Android sin red (AC04–AC12)

- **Fecha:** 6 dic. 2026 (America/Guayaquil; UTC 7 dic. ~01:13–01:20).
- **Equipo:** MacBook Apple Silicon (`arm64`, macOS 27.0), Flutter 3.47.5 / Dart 3.13.4, JBR 25.0.4.1.
- **Dispositivo:** emulador `emulator-5554`, AVD `mars_pixel_api36` (Pixel 7, imagen `system-images;android-36;google_apis;arm64-v8a`, Android 16), 1080×2400.
- **APK:** `flutter build apk --debug --no-pub` desde el árbol de trabajo de `feat/m05-m06-expeditions` (antes de los commits M05/M06); SHA-256 `46c3b4950b61596f4e35ef20d651a9086f1d83e435f56c922cf9c5a8741a7d88`. Las capturas `M06-01/02` y `M05-01` son de la compilación anterior del mismo árbol (`ddd6dcf9…`), que solo difería en la posición del indicador de modo y en el chip de región bloqueada.
- **Sin red:** `cmd connectivity airplane-mode enable`, `svc wifi disable`, `svc data disable`; `airplane_mode_on=1` y `dumpsys connectivity` → `Active default network: none` durante todo el flujo. Al terminar se restauró la conectividad del emulador.
- **Conducción:** `adb shell input` con un script que localiza nodos por etiqueta de accesibilidad (`uiautomator dump`); las comprobaciones de base de datos usan `run-as … sqlite3` sobre el archivo real de la app.

| Paso | Resultado observado |
|---|---|
| Explorar Perseverance (arranque en frío offline) | Banner `708 puntos · 559 tramos`, sols 13–2022 ([captura](M06-01-offline-perseverance.png)). |
| Cambiar a Curiosity | `1394 puntos · 1325 tramos`, sols 3–5093 ([captura](M06-02-offline-curiosity.png)). |
| Planificar en Gale: 4 toques en modo plan + 1 toque lejos del recorrido | 4 puntos numerados, cada uno sobre un punto de paso (`18_786`, `39_444`, `87_420`, `114_2214`); tramos 3.44 / 4.89 / 3.72 km, total 12.05 km. El quinto toque mostró «Ese punto queda fuera de la región verificada (datos NASA + 2 km)…» y no se añadió ([captura](M05-01-editor-route-and-outside-rejection.png)). |
| Bajar el punto 1 → Deshacer | Orden 39_444, 18_786, … y total 14.36 km ([captura](M05-02-reordered.png)); deshacer restauró el orden y 12.05 km (AC06). |
| Guardar sin nombre | «Escribe un nombre para la expedición (1 a 80 caracteres).» y ninguna fila escrita ([captura](M05-03-validation-blank-name.png)) (AC07). |
| Nombre «Ascenso al Monte Sharp» → Guardar | Título pasa a «Editar expedición»; la lista muestra la expedición al instante con 4 puntos, 12.05 km y `2026-12-07 01:17 UTC` ([captura](M06-04-list-after-save.png)) (AC08). |
| **Cierre real** y reapertura | `pidof` 5833 → `am force-stop` → sin proceso → `am start -W`: `LaunchState: COLD`, `TotalTime: 2428` ms, nuevo PID 6860, aún en modo avión. La expedición aparece igual ([captura](M06-05-list-after-relaunch.png)) (AC12). |
| Abrir → quitar el punto 3 → Guardar | Abre en modo «Navegación»; 3 puntos, 11.50 km ([captura](M06-06-edited-after-relaunch.png)). |
| Eliminar → Cancelar | Diálogo «¿Eliminar expedición?… con sus 3 puntos» ([captura](M06-07-delete-confirmation.png)); tras cancelar, SQLite `1` expedición y `3` puntos (AC10). |
| Eliminar → Confirmar | Estado vacío «Aún no tienes expediciones» ([captura](M06-08-after-delete.png)); SQLite `0` y `0`: los puntos cayeron por `ON DELETE CASCADE`. |

Base de datos del dispositivo antes y después de la edición (AC09):

```text
antes   expeditions:        1|Ascenso al Monte Sharp|curiosity|1796606258675|1796606258675
        expedition_points:  (1,pos0,18_786) (2,pos1,39_444) (3,pos2,87_420) (4,pos3,114_2214)
después expeditions:        1|Ascenso al Monte Sharp|curiosity|1796606258675|1796606358365
        expedition_points:  (1,pos0,18_786) (2,pos1,39_444) (4,pos2,114_2214)
        count(expeditions) = 1
```

Mismo ID, creación preservada, actualización posterior, sin duplicado, y el punto retenido conserva su ID `4` en su nueva posición.

**Oráculo independiente:** Haversine en Python con R = 3389.5 km sobre las coordenadas guardadas da tramos 3.437 / 4.892 / 3.719 km y total 12.048 km; 11.504 km sin el punto 3; 14.364 km con el orden invertido de los dos primeros. Coincide con los valores mostrados.

**Límites honestos:** el cambio de nombre en la edición no se pudo teclear por `adb` (el teclado del emulador dejó de recibir foco tras un tutorial de lápiz de Gboard); el renombrado y su persistencia están cubiertos por pruebas automatizadas. `TotalTime` de Activity Manager no mide el tiempo hasta un mapa interactivo ni es un perfil release (NFR06 sigue pendiente). No se probó TalkBack. Es un emulador, no un teléfono físico.
