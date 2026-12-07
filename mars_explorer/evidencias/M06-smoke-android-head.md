# AC12 — smoke del candidato correctivo en Android, 7 dic. 2026

- Checkout limpio `fix/m05-m06-completion`, commit `b134243609e020de4ec1badd0f822abd8cc12532`. El diff desde `62eaabd` contiene solo documentación/evidencia; se usó el APK debug de ese árbol de código, SHA-256 `05cc1a1a0c47840e4998f8abdbdf0413b8038e055300c5458cf317c0f0247694`.
- `Medium_Phone_API_37.0`, `emulator-5554`, 1080×2400 px; AVD de solo lectura y sin snapshots. Los intentos previos fallaron por caída del emulador y error EGL. La sesión funcional usó Xvfb, Mesa por software, `-gpu host -feature -Vulkan -memory 2048 -cores 2`. No equivale a prueba en teléfono físico.
- Tras instalar: modo avión, Wi‑Fi y datos desactivados. `dumpsys connectivity` devolvió `Active default network: none` al inicio, después del cierre/reapertura y al terminar. Se restauró la conectividad.

## Evidencia de interacción y persistencia

1. Arranque frío. Perseverance mostró 708 puntos; tras el selector, Curiosity mostró 1394. En Gale se añadieron tres puntos tocando el mapa, se pulsó invertir y deshacer, y se guardó `Gale revision`. El editor mostró 3 puntos, 5.71 km y confirmación de guardado.
2. PID `3982` → `am force-stop` → sin PID → `am start -W` informó `LaunchState: COLD` → PID `4488`. La lista offline mostró una sola expedición.
3. Abrir la expedición, enfocar el campo: UIAutomator mostró `focused=true` y el IME `mInputShown=true`. Se pulsaron las teclas **espacio**, **v** y **Listo** del teclado virtual visible por ADB (no se inyectó texto para el renombrado). El campo conservó `Gale revision v` al cerrarse el teclado. Se invirtió la ruta y se guardó.
4. Lectura local de copias binarias obtenidas con `adb exec-out run-as com.example.explorador_marte cat databases/mars_explorer.db`; consultas Python `sqlite3` en modo solo lectura:

| Estado | ID | Nombre | Creación UTC (epoch ms) | Modificación UTC (epoch ms) | IDs de puntos por posición |
|---|---:|---|---:|---:|---|
| Antes | 1 | `Gale revision` | 1796680108275 | 1796680108275 | `1,2,3` |
| Luego | 1 | `Gale revision v` | 1796680108275 | 1796680192661 | `3,2,1` |

5. Segundo cierre real y arranque frío offline: una sola ruta con el nombre editado y 5.71 km. Cálculo independiente con vectores unitarios 3D (ángulo por producto punto) sobre los puntos ordenados en SQLite: **5.7075392738 km**, consistente con el redondeo de la app. Esto no comprueba transitabilidad.
6. Cancelar el primer diálogo de borrado conservó `1` expedición y `3` puntos; confirmar el segundo dejó `0` y `0`. Consultas hechas sobre el archivo real.

Se repitió después `flutter test --no-pub --reporter expanded integration_test/expedition_persistence_test.dart -d emulator-5554`: **15/15**, con SQLite real, incluido rollback, repetición de tick y reloj atrasado. Se recompiló el APK debug y volvió el mismo SHA-256. En host, el checkout pasó resolución con lockfile, formato (57 archivos), arquitectura (12/12), análisis fatal-info y 175/175 pruebas; LCOV 2109/2431 global, 199/213 dominio. Dart MCP `analyze_files` sin autofix devolvió `No errors` en las capas del delta y la prueba SQLite.

No se midió NFR06, no se probó TalkBack ni se afirma verificación física. CI remoto aún corresponde al head anterior `9e08ab73`; no se publicó ningún APK.

## APK release local, no publicado

`flutter build apk --release --no-pub` falló después de la integración: el registrant generado para debug aún incluía `IntegrationTestPlugin`, que Gradle excluye del classpath release. Se verificó en el SDK que `--no-pub` omite la regeneración del registro. `flutter pub get --enforce-lockfile` seguido de `flutter build apk --release` y `git diff --exit-code -- pubspec.lock` pasó sin cambiar dependencias o editar el registrant.

- `build/app/outputs/flutter-apk/app-release.apk`, 52 042 780 bytes; SHA-256 `324fb7c7d21b3c6aeb2778e24d89a1aa3449332e38945189a6431c433d2dbc96`.
- `apksigner verify` pasó con la configuración de firma debug para la entrega académica ya presente en Gradle. Versión `1.0.0+1`, mínimo API 24, objetivo API 36. `aapt dump permissions` no mostró `INTERNET` ni permisos sensibles; sí el permiso interno de receptor del paquete.
- Los cuatro archivos y el manifiesto dentro del APK coinciden con los hashes fijados. El emulador volvió a caerse tras las pruebas debug; **no se instaló ni se ejecutó este release**. No se le atribuye el smoke debug.
