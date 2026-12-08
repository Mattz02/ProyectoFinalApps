# Candidato integrado P0 — verificación posterior al reinicio

**Commit:** `2d626dfff0c9f18385915e12c26946faec9ea3c0` (merge PR #3). **Árbol:** idéntico al de `b134243`. No contiene F10 ni otros cambios de M07.

Worktree persistente `ProyectoFinalApps/.worktrees/m07/mars_explorer`. Flutter 3.47.5. Después de los hashes y `flutter pub get --enforce-lockfile`: `flutter build apk --debug --no-pub`, `flutter build apk --release`, `git diff --exit-code -- pubspec.lock`. APKs en `build/app/outputs/flutter-apk/`, no publicados:

| Variante | SHA-256 | Evidencia |
|---|---|---|
| Debug | `dc21444c6c17f6c58ecc6b412acb424eb6b894280a761f850a08422c7d92b292` | Compilado, manifiesto y cuatro assets verificados; no se instaló este binario. |
| Release académico | `698388d822e56a9336acba0e7f7535eeb54ceb5eda5c6728611a9cad4d0d6550` | 52 042 780 bytes; firma debug de Gradle verificada con `apksigner verify`; versión `1.0.0+1`, min SDK 24, target 36; manifiesto y cuatro assets verificados; **instalado y ejecutado**. |

## Smoke release offline — AVD API 37, `emulator-5554`

Con Xvfb y Mesa software, se instaló por ADB; modo avión y Wi‑Fi/datos apagados. `dumpsys connectivity`: `Active default network: none` al inicio y al final. Se restauró conectividad. Evidencia de interfaz tomada con UIAutomator:

1. Arranque en frío en Perseverance: **708 puntos**. Cambio a Curiosity: **1394 puntos**. Tres toques en el mapa de Gale, inversión/deshacer y guardado de `Candidato release`, 3 puntos, **5.71 km**.
2. PID `2221` → `am force-stop` → ausencia de PID → arranque frío con PID `3824`. La lista mostró la ruta sin red ni cuenta.
3. Al abrirla, `mInputShown=true`. Se pulsaron **espacio**, **v** y **Listo** del teclado virtual visible mediante ADB; el nombre `Candidato release v` persistió en el editor y en la lista. Se quitó el punto intermedio: **2 puntos, 4.78 km**; se guardó.
4. Segundo cierre real y arranque frío: la lista conservó el nuevo nombre, 2 puntos y 4.78 km. Cancelar la eliminación conservó la entrada; confirmar la eliminación produjo «Aún no tienes expediciones».

Este smoke prueba el APK **release** mediante UI, no inspecciona el archivo privado de SQLite. La evidencia de atributos internos, rollback y cascada está en los 15/15 de integración y el [smoke debug histórico](M06-smoke-android-head.md), sobre el mismo árbol de código, pero no se reejecutaron en este ciclo. No se midió hasta mapa interactivo con el protocolo NFR06, no se probó TalkBack ni un dispositivo físico. No se publicó, etiquetó ni incluyó un APK en Git.
