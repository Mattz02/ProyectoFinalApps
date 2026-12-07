# M05/M06 — correcciones locales, 7 dic. 2026 UTC

Rama `fix/m05-m06-completion`, base `9e08ab73b543afb28fcf23aeb13f56ebd38610f3`, código verificado hasta `62eaabd`. Flutter 3.47.5 / Dart 3.13.4, openSUSE; AVD `Medium_Phone_API_37.0` (`emulator-5554`). Sin dependencias nuevas ni migración de esquema.

## Regresión AC09, antes y después

Se aplicó sin cambios el parche `evidencias/M06-ac09-regression.patch` del checkout original antes de tocar el datasource. Los primeros intentos de Android no completaron por caída del emulador; no cuentan como rojo. Con el AVD en `-gpu host -feature -Vulkan` y `LIBGL_ALWAYS_SOFTWARE=1`, se ejecutó:

```bash
flutter test --no-pub integration_test/expedition_persistence_test.dart \
  -d emulator-5554 --plain-name AC09 --reporter expanded
```

- **Antes:** salida 1, `+3 -2`. Fallaron `clock before creation still advances modification` y `same millisecond and regressed clock persist in order`, ambos `Expected: true / Actual: <false>` al exigir avance de `updatedAtUtc`. El test host complementario sobre el datasource real y un doble de transacción obtuvo `Expected: a value greater than <2000> / Actual: <2000>`.
- **Después (`215c76e`):** salida 0, **5/5** en SQLite Android con el mismo comando; **1/1** en el test host. La transacción lee la modificación previa, avanza al menos un milisegundo cuando el reloj no avanza y conserva la creación. La integración reabre el archivo y comprueba orden de puntos y de expediciones.

## Resto de comprobaciones

| Caso / comando | Resultado |
|---|---|
| AC08 · `test/presentation/expeditions_page_test.dart` | Rojo inicial: campo seguía habilitado durante una escritura diferida. Después, la prueba del flujo lista → editor → guardar comprueba bloqueo de edición y vuelta, una sola escritura y lista actualizada sin refresco manual (`8f6eed2`). |
| AC21 · `test/presentation/expedition_editor_page_test.dart` | Rojo inicial: el foco primario desaparecía al aplicar el inset. Después, se verifican conexión de entrada y selección, Tab → Siguiente → Listo, áreas seguras simuladas, 360×640 y 412×915 a 1×/2× (`b869a87`). |
| AC07 · llamadas directas a `ExpeditionRepositoryImpl` | Cinco regresiones iniciales rojas: se aceptaban nombre vacío/largo, 1/201 puntos y coordenada fuera de región. En verde: casos inválidos sin llamadas de escritura, 2/200 puntos válidos, recorte Unicode, referencia con carácter de control, rechazo sin región disponible y errores tipados visibles en el editor (`62eaabd`). |
| `flutter test --no-pub integration_test/expedition_persistence_test.dart -d emulator-5554` | **15/15**, incluyendo reapertura real, rollback, bloqueo de cambio de región, cascada y estado SQLite intacto ante borradores inválidos. Usa extensiones sintéticas aisladas; las extensiones NASA se verifican por separado. |
| `flutter pub get --enforce-lockfile`; `python3 -B scripts/rover_snapshots.py` | OK, lockfile intacto; cuatro tamaños/conteos/hashes fijados verificados. |
| `flutter test --no-pub test/data/planning_region_snapshot_test.dart test/domain/expedition_domain_test.dart` | **32/32**, incluyendo las cajas de ambos rovers, bordes a tolerancia declarada y no solapamiento. Se invocó `mars-data-testing` para esta revisión; no fue un ensayo controlado. |
| Formato de `lib test scripts integration_test`; `flutter analyze --no-pub --fatal-infos`; `flutter test --no-pub --coverage` | 57 archivos sin cambios de formato; análisis sin hallazgos; **175/175**, incluye arquitectura **12/12**. LCOV: **2109/2431** líneas instrumentadas globales, **199/213** en dominio. |
| `flutter run --machine --no-pub -d emulator-5554` → `app.restart` | App debug inició y el hot restart devolvió `code: 0`. Flutter CLI local, no MCP. |
| `flutter build apk --debug --no-pub` | OK. SHA-256 `05cc1a1a0c47840e4998f8abdbdf0413b8038e055300c5458cf317c0f0247694`. Se verificaron el manifiesto y los cuatro snapshots dentro del APK; no se publicó. |
| Smoke AC12 en el APK corregido, ADB/UIAutomator | APK instalado; arranque en frío con modo avión y Wi-Fi apagado, Perseverance (708 puntos) y Curiosity (1394 puntos) comprobados. El guion de gestos y teclado no completó la creación: no consiguió alcanzar el botón de coordenadas en el segundo punto. No se acreditan CRUD offline ni reinicio de la app corregida mediante este smoke. Se restauró la conectividad. |

Pendientes: TalkBack en dispositivo, revisión humana y CI en el commit correctivo. El CI de la base no acredita este delta. La entrada de texto y el desplazamiento del smoke por ADB no sustituyen la verificación con lector de pantalla.
