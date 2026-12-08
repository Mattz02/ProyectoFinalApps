# MCP Dart/Flutter

**Ciclo M07 (`52a028d`):** `opencode mcp list` confirmó servicio conectado;
la ayuda del SDK confirmó las capacidades. En el Android AVD debug,
`dtd listDtdUris` descubrió una instancia, `dtd connect` registró la
aplicación, y dos llamadas `hot_reload` devolvieron `Hot reload succeeded`.
Se omitieron las URI locales del registro. Esto verifica el diálogo MCP y
la recarga del candidato de desarrollo, no reemplaza release, SQLite o CI.
QA volvió a cargar `mars-data-testing` para derivar oráculos independientes;
no equivale a un ensayo del efecto de la skill.

Configuración existente en [`opencode.jsonc`](../opencode.jsonc): servidor local `dart-flutter`, comando `["dart","mcp-server"]`. OpenCode es el host; el cliente MCP envía solicitudes por **stdio** al SDK local. DTD y VM Service se usan aparte para inspeccionar o controlar una app en ejecución; MCP no es REST. Se verificó `opencode mcp list` conectado y `dart mcp-server --version` **1.2.2** en la auditoría del 5 dic. 2026.

| Momento | Operación y resultado real | Límite |
|---|---|---|
| Auditoría previa | `dart-flutter_analyze_files`, raíz de la app, `paths: ["lib/main.dart","test/widget_test.dart"]`, `applyFixes: false` → `No errors`. [Informe previo](../evidencias/multi-agent-environment-report.md). | Alcance: dos archivos del scaffold en esa fecha. No es una llamada M01 ni sustituye pruebas o CI. |
| M01, 6 dic. | `read_package_uris` leyó `pubspec.yaml` de Provider, sqflite, path y analyzer en el cache resuelto; `rip_grep_packages` en `sqflite_android/android` mostró `compileSdk = flutter.compileSdkVersion`, `minSdk = 19`. | Ayudó a verificar paquetes y compatibilidad declarada; no ejecuta la app ni demuestra seguridad o persistencia. |
| M01, 6 dic. | DTD descubrió una instancia y permitió conexión, sin apps registradas. La solicitud MCP de hot restart no encontró app; se ejecutó hot restart local mediante `flutter run -d linux --no-pub`, confirmado en 478 ms. | El reinicio exitoso no fue por MCP; no demuestra soporte SQLite Linux. URI sensible omitida. |

Usar raíces específicas y análisis sin autofix en revisiones. El perfil pide permiso para `dart-flutter_*`; el comando del servidor no reduce por sí mismo las capacidades publicadas. Proponer configuración explícita para deshabilitar ejecución, sesión y cambios fuera de casos aprobados, verificar con acciones inocuas, y mantener credenciales/referencias restringidas fuera de los montajes visibles. No se cambiaron perfiles ni configuración MCP. La skill `mars-data-testing` fue invocada en la auditoría previa; su evaluación controlada sigue pendiente.

En M02–M04, `analyze_files` sin autofix reportó `No errors` en el dominio y adaptador y, tras la integración, en `lib/` y las pruebas de assets/Explorador. `read_package_uris` inspeccionó el `pubspec.yaml` y la licencia instalada de `crypto`; `rip_grep_packages` confirmó el export SHA-256. DTD se conectó sin apps registradas; el hot restart del Explorador se ejecutó localmente con Flutter Linux y tardó 760 ms. El smoke APK Android se hizo con ADB, no MCP.

## Claude Code en macOS — M05/M06 (segundo colaborador, 6 dic. 2026)

La configuración de OpenCode no se reutiliza. Con aprobación humana se registró el servidor oficial en **ámbito local** de Claude Code (no versionado; ninguna `.mcp.json` ni settings en el repo):

```bash
claude mcp add --transport stdio --scope local dart-flutter -- \
  ~/development/flutter/bin/dart mcp-server \
  --disable create_project --disable dart_fix --disable dart_format \
  --disable pub --disable flutter_app_lifecycle --disable flutter_driver
```

Mínimo privilegio: se desactivaron las capacidades que crean proyectos, aplican correcciones, reformatean, cambian dependencias o lanzan/controlan apps. `claude mcp get dart-flutter` → `✔ Connected`, stdio. Servidor `dart mcp-server --version` **1.2.2** (Dart 3.13.4 del Flutter 3.47.5 fijado). Claude Code **2.1.337**.

| Operación real | Resultado | Límites |
|---|---|---|
| Sesión headless `claude -p` dentro de `mars_explorer/`, modelo `claude-haiku-5-5`, `--allowedTools mcp__dart-flutter__analyze_files,mcp__dart-flutter__add_roots`. El host llamó `mcp__dart-flutter__analyze_files` con `applyFixes: false`, raíz `file://…/mars_explorer`, rutas `lib/domain`, `lib/data`, `lib/presentation/viewmodels` y las dos páginas nuevas de expediciones. | `No errors`. El modelo intentó antes `mcp__dart-flutter__roots` (no incluido en la allowlist) y Claude Code lo **denegó**: «Claude requested permissions to use mcp__dart-flutter__roots, but you haven't granted it yet». | La sesión principal se inició fuera del proyecto y no cargaba el servidor de ámbito local; por eso la invocación se hizo con una sesión headless del mismo Claude Code. El análisis corresponde al árbol de trabajo en ese momento; el CLI (`flutter analyze --fatal-infos`) sigue siendo el gate. No sustituye pruebas ni CI. |
