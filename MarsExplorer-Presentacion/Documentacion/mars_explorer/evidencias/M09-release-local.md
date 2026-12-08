# Candidato Android M07 — 7 dic. 2026

**Código de la app:** `52a028d`, rama `feat/m07-mission-budget`, base
`2d626df`. **APK release:** `mars-release-backup/MarsExplorer-M07-52a028d-release.apk`,
SHA-256 `3c18105c70fa16cb101243227ed325ae3dd8843870a7d6d30d88f9dbbc259523`.
**Respaldo P0:** `mars-release-backup/MarsExplorer-P0-2d626df-release.apk`,
SHA-256 `698388d822e56a9336acba0e7f7535eeb54ceb5eda5c6728611a9cad4d0d6550`.
Copiado y verificado antes de editar/compilar, fuera de `build/`, `/tmp`
y del worktree. No publicados ni incluidos en Git.

## Pruebas ejecutadas

| Comando / control | Resultado |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test scripts integration_test` | 69 archivos, sin cambios. |
| `flutter analyze --no-pub --fatal-infos` | Sin hallazgos. |
| `flutter test --no-pub --coverage --reporter expanded` | 185/185, incluye arquitectura 13/13. Global 2353/2675 (88,0 %), dominio 244/258 (94,6 %). |
| `flutter test integration_test/expedition_persistence_test.dart -d emulator-5554 --reporter expanded` | 15/15 frescas en SQLite Android durante M07. |
| `python3 -B scripts/rover_snapshots.py` y `git ls-files` | Cuatro hashes/rutas rastreadas, sin descarga. Manifiesto y cuatro bytes/hash contra los originales también comprobados dentro del release. |
| `flutter build apk --release`, `apksigner verify`, `aapt dump badging`, `adb install -r` | OK: `1.0.0+1`, min API 24, target 36, firma debug académica, sin permiso de red ni ubicación; el único permiso declarado es del receptor interno. |
| `python3 -B scripts/android_release_smoke.py --adb …` | Primera ejecución: el script interpretó mal una etiqueta semántica agrupada; no se completó. Segunda: flujo offline completo; se mantuvo `Active default network: none`. |

Release, `emulator-5554`, API 37, pantalla 1080×2400 a 420 dpi:
Perseverance (708) → Curiosity (1394) → dos rutas de Gale → simulación →
guardar → cierre real y arranque → renombrar con teclado y reordenar →
segundo cierre/reapertura → comparar → cancelar y confirmar eliminación.
Resultado observado en este ensayo: **B − A: −4,63 km · −1,16 h en movimiento**.
Las rutas de prueba se eliminaron, sin limpiar datos de la app.

## Accesibilidad

- Regresión 360×640 a 2×, etiqueta/delta semántico, controles del editor
  y formulario recuperable. Contraste de borde `#6E7B91`: 4,31:1 con
  fondo y 3,55:1 con superficie, según luminancia relativa.
- TalkBack se habilitó temporalmente en el AVD, servicio enlazado y foco
  verde sobre el título de la página en la captura local
  `M09-talkback-focus.png`; se observó Curiosity (1394 puntos) con el
  servicio activo. Los dos fotogramas de la prueba con toque/doble toque
  fueron idénticos: no se atribuye la activación a un gesto concreto.
  Se restauró la configuración previa. No se verificó el audio (AVD sin
  audio), la navegación completa F10 con TalkBack ni un equipo físico.

## NFR06 — evidencia y límites

Cinco arranques fríos del release, sin red, hasta que UIAutomator
devuelve la jerarquía con mapa de Perseverance: **3305, 3268, 3343, 3266,
3341 ms**, mediana **3305 ms**, rango **3266–3343 ms**. El sondeo espera
inactividad de la UI; es un **límite superior** de mapa observable, no
una medición al primer gesto. `ActivityManager TotalTime` por separado
fue 1118, 1027, 974, 1068 y 1060 ms; tampoco mide mapa interactivo.

Medición refinada en el mismo release y AVD, sin red:
`python3 -B scripts/android_startup_probe.py --adb …`. Tras calibrar dos
estados visibles (mapa y detalle), se compararon muestras deterministas de
píxeles del framebuffer. En cada arranque en frío se pulsó el primer
waypoint al detectar el mapa y se esperó a observar el detalle:

| Ensayo | Mapa visible (ms) | Respuesta visible al primer toque (ms desde inicio) |
|---:|---:|---:|
| 1 | 2762 | 3616 |
| 2 | 2608 | 3569 |
| 3 | 2577 | 3479 |
| 4 | 2385 | 3073 |
| 5 | 2753 | 3480 |
| Mediana | **2608** | **3480** |

Rangos 2385–2762 y 3073–3616 ms. Son límites superiores medidos en el
host, con el muestreo de framebuffer y la inyección ADB incluidos. La
primera ejecución de calibración falló porque UIAutomator se invocó
antes de disponer de una jerarquía; la espera añadida se aplica solo
a la calibración, no a los cinco arranques cronometrados. Se restauró
la conectividad anterior. Estos resultados no son timestamps internos
de Flutter ni una medición en dispositivo físico.

`flutter drive --profile --no-dds --no-pub -d emulator-5554
--driver=scripts/performance_driver.dart
--target=integration_test/expedition_performance_test.dart`. La primera
ejecución sin `--no-dds` falló al conectar el VM Service desde el AVD.
La repetición pasó y generó `M08-expedition-performance.json` en el
respaldo local. Pan de 600 ms y gesto de dos dedos; 12 ciclos de
invertir/deshacer por tamaño. Renderizador emulado Mesa por software,
no GPU física.

| Recorrido | Frames | Build p90 ms | Raster p90 ms | Frames fuera de presupuesto raster |
|---|---:|---:|---:|---:|
| Pan/zoom | 29 | 1,825 | 54,235 | 29 |
| Editar 2 puntos | 24 | 7,673 | 59,630 | 24 |
| Editar 20 puntos | 24 | 13,743 | 55,971 | 24 |
| Editar 200 puntos | 21 | 41,148 | 116,856 | 21 |

El caso de 200 puntos muestra costo también en el hilo de UI, además de
rasterización lenta. El mapa se vio en menos de 3 s en esta muestra,
pero no se afirma un primer gesto verificado dentro de 3 s ni fluidez
en hardware físico. La prueba de perfil no es el APK probado para la
entrega; se reinstaló ese release después.

Logs y LCOV en `mars-release-backup/`, directorio local junto a
`mars_explorer/`; los logs de VM/emulador no deben publicarse sin redactar
identificadores de sesión. M07 requiere revisión humana y CI de su SHA
antes de considerar una entrega final.

**Respaldo visual local:** `M09-demo-visual-offline-playback.mp4`
(13,708 s, 720×1600) muestra los dos rovers y la entrada al editor,
con la red desconectada. La copia se decodificó de principio a fin
y se contrastaron fotogramas extraídos. `M09-budget-release.png`
muestra el simulador en el mismo APK. No sustituye una grabación
completa con el flujo de persistencia, comparación y narración.
