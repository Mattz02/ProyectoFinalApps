# Traspaso a Claude Code en macOS — M05 y M06

> **Archivo histórico.** El segundo colaborador implementó M05/M06 en el PR #3; el responsable actual figura en `docs/progress.md`. Los cuatro JSON originales ya están rastreados y, desde `aaadcac`, se validan primero con `python3 -B scripts/rover_snapshots.py` desde `mars_explorer/`. `--fetch` queda reservado a recuperación autorizada. Ver [README](../README.md) y [procedencia](data_provenance.md). No usar las antiguas instrucciones de bundle ni distribución como receta vigente.

## Instrucciones originales (históricas)

M02–M04 fueron revisados y aprobados por el supervisor el 6 de diciembre de 2026. La segunda persona es responsable de M05 y M06; este traspaso no implementa M05/M06. `AGENTS.md` sigue siendo la constitución; leer `CLAUDE.md`, `docs/progress.md` y `spec/` antes de editar. Partir del HEAD de `feat/m02-m04-rover-explorer` comunicado por el primer colaborador, no de `main` sin el Explorador. Usar una rama nueva, `feat/m05-m06-expeditions`, desde ese SHA con la autorización del supervisor. No editar ni publicar en la rama del primer colaborador.

## Bootstrapping sin subir datos al repositorio público

Los cuatro originales **no viajan en Git** mientras la redistribución siga sin confirmarse. El manifiesto, fuentes, SHA-256 y el script sí se comparten. Desde la raíz de Git, el primer colaborador puede generar un bundle incremental **de la única rama revisada** tras confirmar su HEAD:

```bash
git bundle create "$HOME/mars-explorer-handoff.bundle" \
  origin/main..feat/m02-m04-rover-explorer
git bundle list-heads "$HOME/mars-explorer-handoff.bundle"
```

No usar `--all` ni adjuntar APK, copias NASA, capturas locales, archivos de curso ni configuraciones personales. En un clon que ya tenga la base `6814045`, verificar el bundle recibido y contrastar su SHA con el de la entrega:

```bash
git fetch origin main
git bundle verify "$HOME/mars-explorer-handoff.bundle"
git fetch "$HOME/mars-explorer-handoff.bundle" \
  refs/heads/feat/m02-m04-rover-explorer:refs/remotes/handoff/rover-explorer
git rev-parse refs/remotes/handoff/rover-explorer
# Comparar la salida con el SHA que envió el primer colaborador.
git switch -c feat/m05-m06-expeditions refs/remotes/handoff/rover-explorer
cd mars_explorer
```

Adquirir los datos directamente desde NASA y comprobar las versiones fijadas:

```bash
python3 -B scripts/rover_snapshots.py --fetch
python3 -B scripts/rover_snapshots.py
```

No modificar hashes para aceptar datos nuevos ni usar fixtures como datos de producción. Si falla, registrar URL/error y pedir una instantánea autorizada o aprobación para validar una actualización. Ver [procedencia](data_provenance.md). El CI público heredado aún no prepara los assets. El [parche de instalación manual](../evidencias/M04-ci-and-claude-setup.patch) agrega ese paso y las instrucciones a `CLAUDE.md`; restringe la publicación de APK con datos a la aprobación explícita `MARS_APK_REDISTRIBUTION_APPROVED=true`. Dejar esa variable sin configurar mientras los términos sigan pendientes. Aplicar antes del PR; el traspaso local no depende de GitHub Actions.

## macOS → emulador Android

Instalar las herramientas en el equipo de la segunda persona. No se probó macOS, Claude Code ni un emulador anfitrión macOS desde este equipo.

| Requisito | Configuración |
|---|---|
| Flutter / Dart | Usar [Flutter estable 3.47.5](https://docs.flutter.dev/install/archive) con Dart 3.13.4. El [manifiesto oficial para macOS](https://storage.googleapis.com/flutter_infra_release/releases/releases_macos.json) publica `flutter_macos_arm64_3.47.5-stable.zip` para Apple Silicon y `flutter_macos_3.47.5-stable.zip` para Intel. Ambos tienen framework `6a19cca56475dbfba1478ee68d7bd0c2ef891da1`. |
| Android Studio / SDK | Elegir instalador nativo para la CPU del Mac. SDK Manager: plataforma **36**, build-tools **36.0.0**, NDK **28.2.13676358** side by side, Command-line Tools, Platform-Tools y Android Emulator. El SDK suele estar bajo `~/Library/Android/sdk`; confirmar su ruta local en Android Studio. Aceptar licencias con `flutter doctor --android-licenses`. |
| Java | Usar un JDK **25** para igualar la versión mayor de CI y de Flutter en Linux; verificar el Java efectivo con `flutter doctor -v`. Gradle Wrapper **9.3.1**, AGP **9.1.0** y target Java/Kotlin **17** (distinto del JDK que ejecuta Gradle). Usar el JBR de Android Studio si coincide o seleccionar un JDK local compatible con autorización; no editar Gradle para ajustar rutas personales. |
| AVD | Crear en Device Manager un dispositivo virtual de teléfono con una imagen Google APIs disponible: **`arm64-v8a` en Apple Silicon**, **`x86_64` en Intel**, API 36 o superior compatible con el SDK. No se necesita el nombre de AVD ni el ID del emulador de Linux. Usar el ID real que imprima `flutter devices`. |
| Otros | Git, shell y Python 3 para verificar/restaurar snapshots. Claude Code se instala solo en el equipo de la segunda persona. **No** se exige `flutter build macos`, CocoaPods, firma de macOS ni pruebas SQLite Linux/FFI para entregar Android. Resolver solo los diagnósticos relacionados con Android. |

Añadir el `bin` del Flutter elegido y los `platform-tools`/`cmdline-tools` del SDK a `PATH` en la configuración personal. No versionar el perfil del shell, `android/local.properties`, `org.gradle.java.home`, rutas de Java o ajustes privados de Claude.

```bash
flutter --version
flutter doctor -v
flutter devices
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test scripts
flutter test --no-pub test/architecture_test.dart
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --coverage
flutter build apk --debug --no-pub
flutter run -d <ID-que-reporta-flutter-devices> --no-pub
```

Confirmar Perseverance → Curiosity y detalle sin red en el emulador. Registrar fecha, SHA, `uname -m`, versiones, ID real, comandos y resultados. Después de M06, comprobar SQLite con cierre/reinicio de la app y reapertura de la misma base; un hot restart no prueba persistencia.

## Claude Code y MCP

Arrancar `claude` dentro de `mars_explorer/`, no en la raíz Git. Verificar `/mars-data-testing` o el descubrimiento de skills; las dos copias revisadas de `SKILL.md` son idénticas byte a byte. Usar `cmp` si cambia alguna y no cambiar la especificación para demostrar la herramienta. La invocación en Claude no está verificada.

Con aprobación y con `dart` del SDK fijado en `PATH`, verificar las opciones en la versión instalada según la [documentación oficial de Claude Code](https://code.claude.com/docs/en/mcp):

```bash
claude --version
dart mcp-server --help
claude mcp list
# Solo si no existe ya y el supervisor lo autorizó:
claude mcp add --transport stdio --scope local dart-flutter -- dart mcp-server
claude mcp get dart-flutter
```

Comprobar `/mcp` en la sesión y obtener evidencia real con análisis de solo lectura, sin autofix; no activar herramientas innecesarias. `--scope local` mantiene la configuración personal fuera del repositorio. No copiar la configuración OpenCode como si fuera compatible ni añadir `.mcp.json`, `.claude/settings*.json`, tokens o rutas absolutas al PR. Si el MCP o la skill no están disponibles, informar el límite sin inventar una ejecución y continuar con CLI dentro del alcance aprobado.
