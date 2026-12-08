# Mars Explorer — Rover Atlas & Expedition Planner

Proyecto de Programación Asistida de Aplicaciones · Universidad San Francisco de Quito (USFQ).
Inspirado en el challenge 8 de NASA Space Apps: *Interplanetary Survival Guide: Martian Map*.

**Entrega académica:** [README académico](docs/README_ACADEMICO.md), [guía de ejecución y demo](docs/GUIA_EJECUCION_DEMO.md) y [auditoría frente a las instrucciones del curso](docs/AUDITORIA_ENTREGA.md).

Mars Explorer permite explorar los recorridos históricos de Perseverance (Jezero) y Curiosity (Gale / Mount Sharp) y planificar, guardar y comparar expediciones hipotéticas sin conexión a Internet.

**Plataforma de entrega:** Android. Se puede desarrollar desde macOS o Linux. La compilación de escritorio Linux se ha verificado en el ciclo M04; el escritorio nativo de macOS y la persistencia de escritorio no se consideran requisitos de entrega.

## 1. Estado del proyecto y alcance

| Hito | Estado de la aplicación integrada |
|---|---|
| M00 | Especificación, arquitectura y planificación aprobadas. |
| M01 | Fundamentos, pruebas de arquitectura y CI integrado. |
| M02 | Cuatro instantáneas originales NASA/JPL MMGIS, manifiesto y parser verificados localmente. |
| M03 | Haversine, proyección local reversible y mapa interactivo. |
| M04 | Explorador de ambos rovers, selección y detalles de puntos, créditos y estados de error. Aprobado localmente por el supervisor. |
| M05–M06 | Editor y CRUD SQLite integrados por [PR #3](https://github.com/Mattz02/ProyectoFinalApps/pull/3) en `2d626df`. |
| M07 | Simulación F10 y comparación de rutas de una misma región. [PR #4](https://github.com/Mattz02/ProyectoFinalApps/pull/4) integrado en `dce6c82`; [CI del merge](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47969451938) verde. |
| M08–M09 | Verificaciones y defensa. El [experimento de orquestación](docs/agent_evaluation.md) fue evaluado a ciegas por un supervisor independiente: ambas entregas obtuvieron 30/30; el agente único tardó 51 s y el flujo orquestado 388 s. No se publicó nada. |

Consultar [el registro de progreso](docs/progress.md), [el roadmap](docs/roadmap.md) y los PRs para conocer el estado vigente. Los resultados de CI del ciclo M02–M04 deben comprobarse en el PR correspondiente; no se presume que estén aprobados por la existencia de commits locales.

Los cuatro archivos originales se acreditan a **NASA/JPL-Caltech · MMGIS**. Sus conteos, fechas y hashes están en el [manifiesto](assets/manifest.json) y la [procedencia](docs/data_provenance.md). Son instantáneas, no datos en vivo. La retícula es esquemática; no se empaqueta un mapa base fotográfico porque no se verificó alineación ni redistribución. La distancia acumulada no verificable de Curiosity se muestra como no disponible. La distancia modelada usa una esfera de radio medio 3389,5 km. Ni la distancia ni el tiempo modelado describen pendientes, obstáculos o la seguridad de una ruta; la app es educativa e independiente de NASA.

### Uso e instalación local

1. En **Explorar**, alterna entre ambos rovers, selecciona puntos de paso y consulta su procedencia. Arrastra, pellizca y restablece el encuadre.
2. En **Planificar**, añade puntos por mapa o coordenadas, reordena o deshaz cambios. Con dos puntos, abre **Simular presupuesto de misión**. La velocidad, el tiempo y la reserva son supuestos de sesión, no datos históricos ni garantías.
3. En **Mis expediciones**, consulta, modifica o elimina rutas guardadas. **Comparar expediciones** calcula la diferencia **B − A** con los mismos supuestos y sin un regreso implícito.

El candidato Android `1.0.0+1` requiere API 24 o superior y usa firma de depuración académica. Tras autorización de acceso al binario, verifica su SHA-256 y usa `adb install -r ARCHIVO.apk` en el dispositivo de demostración; `-r` conserva datos de una instalación con firma compatible. Los APK se conservan localmente, incluida la [reserva P0](evidencias/M09-smoke-release-p0.md). No existe enlace público de esta entrega ni se autorizó su redistribución. No se declara una licencia para código o datos sin confirmación del titular.

![Simulador de presupuesto de misión ejecutado en Android](evidencias/M09-presupuesto.png)

Captura del APK candidato en el emulador Android. Consulta el [guion de defensa](evidencias/M09-checklist-defensa.md), las [pruebas y hashes del APK](evidencias/M09-release-local.md), la [lista de revisión del PR](docs/cierre_m07.md) y los [créditos](docs/creditos.md). La [propuesta](docs/propuesta.md) y el historial documentan el equipo; la modalidad final y la atribución individual las confirma el supervisor.

## 2. Requisitos de desarrollo

Instalar solo las herramientas que correspondan al sistema y plataforma objetivo. No actualizar arbitrariamente el SDK, Gradle, dependencias ni el lockfile.

| Herramienta | Requisito |
|---|---|
| Git | Obligatorio; identidad personal configurada. |
| GitHub CLI (`gh`) | Recomendado para autenticación, PRs y CI. |
| Flutter SDK | 3.47.5 stable (versión fijada en el CI de M01). |
| Dart | 3.13.4, incluido en ese Flutter; no instalar otro Dart por separado. |
| Android Studio | Recomendado para instalar y administrar SDK y emuladores. |
| Android SDK Platform | API 36 para compilar. |
| Android SDK Build-Tools | 36.0.0. |
| Android NDK | 28.2.13676358 (Side by side). |
| Command-line Tools y Platform-Tools | Instalados; permiten administrar paquetes y usar ADB. |
| JDK | Java 25 es el entorno verificado en Linux y CI; comprobar compatibilidad con el Gradle del checkout y preferir el mismo major. |
| Dispositivo de pruebas | Emulador Android o teléfono físico. API 37 fue usada en la verificación local anterior; API 36 también es una opción si está disponible y es compatible. |
| Python 3, curl y utilidades de shell | Disponibles para adquisición/validación cuando el script del proyecto las requiera. Ver sección 5. |
| Claude Code | Segundo colaborador, instalado y autenticado con su propia cuenta. |
| OpenCode | Primer colaborador; configuración compartida en el repo. No es obligatorio para quien usa Claude Code. |
| Dart/Flutter MCP | Para tareas de ingeniería agéntica; incluido en el Dart compatible. |
| Editor | VS Code, Android Studio, IntelliJ u otro editor. Opcional. |

Las versiones efectivas deben contrastarse con [docs/toolchain.md](docs/toolchain.md), `pubspec.yaml`, `pubspec.lock`, configuración Android y `../.github/workflows/ci.yml`. No usar `flutter upgrade` como solución rutinaria. No se necesita backend, Supabase, API key NASA ni cuentas de usuarios para ejecutar el explorador local, según el alcance aprobado.

## 3. Instalación en macOS (segundo colaborador)

La máquina es macOS, pero la aplicación se ejecutará en Android. No hace falta instalar Xcode completo ni CocoaPods para el objetivo Android. Las Command Line Tools de Apple sí son útiles para Git/Homebrew.

### 3.1. Herramientas básicas

```bash
uname -m
xcode-select --install
```

Si las Command Line Tools ya están instaladas, omitir el segundo comando. `arm64` corresponde normalmente a Apple Silicon; `x86_64` a Intel o a una terminal ejecutada bajo Rosetta. En Apple Silicon usar una terminal nativa ARM64.

Si no tienes Homebrew, seguir su instalación oficial en <https://brew.sh/>. Ejecutar las instrucciones `Next steps` del instalador para añadirlo al PATH (prefijo habitual `/opt/homebrew` en Apple Silicon o `/usr/local` en Intel).

```bash
brew --version
brew install git gh python
brew install --cask android-studio
```

Si alguna herramienta ya está instalada y funciona, no es necesario reinstalarla. Si la versión de macOS no admite el cask actual, descargar una versión compatible desde <https://developer.android.com/studio>.

Configurar tu propia identidad Git; sustituye los valores por los tuyos:

```bash
git config --global user.name "Tu nombre"
git config --global user.email "Tu correo de GitHub"
gh auth login
gh auth status
```

La autenticación debe ser con la cuenta del segundo colaborador, no la del primer desarrollador.

### 3.2. Flutter y Dart

1. Abrir el [archivo oficial de Flutter SDK](https://docs.flutter.dev/install/archive?tab=macos).
2. Seleccionar **Flutter 3.47.5 stable para macOS**, ARM64 (Apple Silicon) o x64 (Intel). Si no aparece la versión exacta, consultar `docs/toolchain.md` y CI antes de elegir otra.
3. Extraer el ZIP descargado en `~/development/`, de modo que exista `~/development/flutter/bin/flutter`. Puede usarse Finder o `unzip` con el nombre real del archivo.
4. Añadir una sola vez a `~/.zshrc` (ajustar la ruta si se extrajo en otro lugar):

```bash
export PATH="$HOME/development/flutter/bin:$PATH"
```

Recargar y verificar:

```bash
source ~/.zshrc
command -v flutter
flutter --version
dart --version
```

Debe coincidir el SDK fijado por el repositorio; Dart viene incluido. No instalar el Dart de Homebrew adicionalmente.

### 3.3. Android SDK, Java y emulador

Abrir Android Studio y completar el asistente inicial. En **More Actions → SDK Manager** (o **Tools → SDK Manager** con un proyecto abierto):

- SDK Platforms: instalar **Android API 36**.
- SDK Tools: marcar **Android SDK Build-Tools**, **Android SDK Command-line Tools (latest)**, **Android SDK Platform-Tools**, **Android Emulator** y **NDK (Side by side)**.
- Activar **Show Package Details** para elegir exactamente Build-Tools `36.0.0` y NDK `28.2.13676358`. Se pueden mantener otras versiones instaladas. CMake solo si una dependencia o el build lo pide.

La ubicación usual del SDK en Mac es `~/Library/Android/sdk`. Confirmar el valor real en Android Studio. Añadir a `~/.zshrc` si corresponde a la ruta instalada:

```bash
export ANDROID_HOME="$HOME/Library/Android/sdk"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
```

```bash
source ~/.zshrc
flutter config --android-sdk "$ANDROID_HOME"
```

Java: usar preferentemente el JBR que trae Android Studio si coincide con el JDK compatible del proyecto. Comprobarlo (ruta usual para una instalación en Applications):

```bash
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/java" -version
flutter doctor -v
```

Si ese JDK es Java 25 y está en dicha ruta:

```bash
flutter config --jdk-dir "/Applications/Android Studio.app/Contents/jbr/Contents/Home"
```

Si se necesita instalar Java 25 por separado, una opción es `brew install openjdk@25` (comprobar su disponibilidad). En ese caso:

```bash
export JAVA_HOME="$(brew --prefix openjdk@25)/libexec/openjdk.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"
java -version
flutter config --jdk-dir "$JAVA_HOME"
```

Para administrar los paquetes desde terminal, si la instalación dispone de `sdkmanager`, la alternativa al SDK Manager gráfico es:

```bash
"$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" \
  "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358"
```

Si el SDK nuevo utiliza otra herramienta CLI o la ruta difiere, utilizar la interfaz gráfica y las instrucciones del SDK instalado, no cambiar el Gradle del proyecto para esquivar el problema.

```bash
flutter doctor --android-licenses
flutter doctor -v
```

Aceptar las licencias que correspondan; algunas versiones recientes de las herramientas indican que el paso de licencias ya no es necesario. Las advertencias de Xcode o Chrome no bloquean Android.

Crear un emulador en **Tools → Device Manager → Create Virtual Device**, elegir un Pixel o dispositivo similar, instalar una imagen Android compatible (Google APIs es suficiente), ARM64 en Apple Silicon y x86_64 en Intel. Usar aceleración gráfica automática. Iniciar el emulador desde Device Manager o:

```bash
flutter emulators
# Sustituir ID_EMULADOR por el ID mostrado arriba:
flutter emulators --launch ID_EMULADOR
adb devices -l
flutter devices
```

Alternativa: teléfono Android con opciones de desarrollador y depuración USB habilitadas; aceptar la autorización del dispositivo. No son necesarios Xcode, simulador iOS ni un Mac configurado para publicar en App Store.

## 4. Instalación en Linux (openSUSE Tumbleweed)

Si las herramientas ya funcionan, conservarlas. En una instalación nueva:

```bash
sudo zypper install git curl python3 unzip xz tar
```

Instalar `gh` si está disponible en los repositorios configurados (`zypper search gh`) o seguir <https://cli.github.com/>. Descargar Flutter 3.47.5 desde <https://docs.flutter.dev/install/archive?tab=linux>, extraerlo en una carpeta propia, por ejemplo `~/development/flutter`, y añadir su `bin` al PATH de `~/.bashrc` o del shell utilizado:

```bash
export PATH="$HOME/development/flutter/bin:$PATH"
```

Instalar Android Studio desde su sitio oficial y seguir el SDK Manager y Device Manager de la sección anterior, con los mismos SDK, Build-Tools y NDK. En Linux el SDK suele estar en `~/Android/Sdk` y el JBR en `<ruta real de Android Studio>/jbr`. Por ejemplo, si Android Studio se instaló en `/opt/android-studio`:

```bash
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
flutter config --android-sdk "$ANDROID_HOME"
/opt/android-studio/jbr/bin/java -version
flutter config --jdk-dir /opt/android-studio/jbr
flutter doctor --android-licenses
flutter doctor -v
flutter devices
```

Las rutas son ejemplos, no requisitos del proyecto. Para el emulador Linux, verificar KVM y permisos según la documentación oficial de Android; usar un dispositivo físico si no está disponible.

**Solo para el escritorio Linux opcional**, instalar las herramientas de compilación nativa si faltan (verificar nombres disponibles con `zypper search`):

```bash
sudo zypper install clang cmake ninja pkg-config gtk3-devel gcc-c++
```

Comprobar `flutter doctor -v`. La advertencia de `eglinfo` no bloquea la compilación Android. El soporte futuro de SQLite en Linux deberá verificarse separadamente; no añadir un adaptador FFI ni cambiar de biblioteca sin aprobación.

## 5. Obtener el proyecto y los datos NASA

### 5.1. Clonar y crear la rama de trabajo

Después de que el PR M02–M04 se haya integrado y el primer colaborador confirme el traspaso:

```bash
git clone https://github.com/Mattz02/ProyectoFinalApps.git
cd ProyectoFinalApps
git switch main
git pull --ff-only origin main
git log -6 --oneline
git rev-parse HEAD
```

Si ya existe un clon, entrar en él, ejecutar `git status` y conservar los cambios propios antes de cambiar de rama. No clonar encima del directorio existente.

Para el segundo colaborador (crear solo una vez):

```bash
git switch -c feat/m05-m06-expeditions
cd mars_explorer
```

Si ya existe esa rama, usar `git switch feat/m05-m06-expeditions` y verificar su base. Si el PR del explorador aún no se integró, solo trabajar desde la rama/commit aprobado que el primer colaborador haya compartido expresamente. Consultar [la guía de traspaso](docs/claude_handoff.md). No iniciar desde un `main` que aún contenga solo el contador.

Todos los comandos Flutter y de adquisición que siguen se ejecutan desde **`mars_explorer/`**, donde está `pubspec.yaml`. Los workflows de GitHub Actions se encuentran en la raíz Git, un nivel superior.

### 5.2. Validar las cuatro instantáneas rastreadas antes de probar o compilar

Desde `mars_explorer/`, verificar primero los cuatro originales incluidos en Git. `aaadcac` corrige los bytes del candidato para mantener los hashes del manifiesto:

```bash
python3 -B scripts/rover_snapshots.py
```

Si pasan, no descargar. Si faltan o falla un hash, comprobar primero el SHA del checkout y respetar `.gitattributes`. Solo como recuperación explícita y autorizada puede ejecutarse `python3 -B scripts/rover_snapshots.py --fetch`, seguida de la verificación sin flags. La app no descarga datos al ejecutarse.

Comprobar que el procedimiento haya terminado sin error, que existan los cuatro archivos en las rutas indicadas por el manifiesto y que se hayan validado sus hashes SHA-256. El manifiesto debe conservar URLs, fecha de instantánea, unidades, convenciones geográficas, atribución y limitaciones. La integridad del asset también se comprueba antes de su lectura en la app, según la implementación reportada en M04.

Si el servidor actualiza los datos, la descarga puede no coincidir con los hashes fijados. **No sustituir los hashes ni modificar las pruebas para hacer pasar una instantánea distinta.** Detener el aprovisionamiento, comunicar el error y recuperar una copia autorizada de la instantánea exacta o aprobar una nueva adquisición científica con su nueva validación. No usar fixtures sintéticos como datos reales de producto. Si hay un problema de derechos, no publicar los datos ni el APK que los empaqueta hasta la aprobación correspondiente.

Fuentes y contexto: [NASA/JPL MMGIS](https://science.nasa.gov/open-science/mars-mapping-open-source/) · [Política de información científica de NASA](https://science.nasa.gov/researchers/science-information-policy_faq/). La disponibilidad pública de una fuente no elimina la necesidad de revisar sus términos concretos. Los créditos y fechas se documentan en `docs/data_provenance.md`.

### 5.3. Dependencias de Dart

```bash
flutter --version
dart --version
flutter pub get --enforce-lockfile
git diff -- pubspec.lock
```

El lockfile debe quedar sin modificaciones inesperadas. No ejecutar `flutter pub upgrade` para corregir una incompatibilidad sin revisar el SDK y el contrato del proyecto. Provider, sqflite y demás dependencias se resuelven automáticamente; no es necesario instalarlas individualmente.

## 6. Ejecutar y compilar

```bash
flutter devices
flutter run -d ID_DISPOSITIVO
```

Reemplazar `ID_DISPOSITIVO` por el identificador de Android que aparezca en la lista. Con el emulador o teléfono seleccionado se puede usar hot reload (`r`) y hot restart (`R`); para comprobar persistencia real se necesita cerrar y volver a abrir la app.

APK local:

```bash
flutter build apk --debug
```

Resultado habitual: `build/app/outputs/flutter-apk/app-debug.apk`.

Para instalarlo por ADB, si hay un único dispositivo conectado:

```bash
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Para varios dispositivos, usar `adb -s ID_DISPOSITIVO install -r ...` con el ID de `adb devices -l`. Si hay un error de firma, no desinstalar una app que contenga datos necesarios sin autorización.

Comprobar el explorador abriendo Perseverance, cambiando a Curiosity, seleccionando waypoints, usando zoom/pan y restableciendo el mapa. Cerrar completamente la app, activar modo avión y desactivar Wi-Fi, abrirla de nuevo y repetir. Tras M06, verificar también crear → guardar → cerrar → abrir → editar → borrar una expedición sin red.

Escritorio Linux opcional, si el entorno y los plugins son compatibles:

```bash
flutter run -d linux
```

No usar `flutter run -d macos` como criterio de entrega. El soporte de escritorio nativo de Mac no ha sido probado por el primer colaborador.

## 7. Pruebas, calidad y CI/CD

Ejecutar desde `mars_explorer/` después del aprovisionamiento de los assets:

```bash
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test scripts
flutter test --no-pub test/architecture_test.dart
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --coverage
flutter build apk --debug --no-pub
```

Cuando existan pruebas de integración para M06, ejecutar también `flutter test integration_test -d ID_DISPOSITIVO` con el dispositivo apropiado. Incluir `integration_test/` en la comprobación de formato si contiene código Dart.

El checker de arquitectura analiza las dependencias para evitar que el dominio dependa de Flutter, SQLite o capas externas y que presentación importe adaptadores concretos. No reemplaza la revisión de SOLID ni la revisión humana.

**Línea base histórica informada por OpenCode:** 12/12 comprobaciones de arquitectura, 45/45 pruebas totales, cobertura de líneas 86,5% global y 91,7% de dominio en M04, análisis estático y formato limpios, APK instalado y ejecución offline en Android. Son resultados de ese checkpoint, no garantías para un checkout nuevo. Repetirlos y registrar el SHA y resultados efectivos.

Cobertura LCOV: `coverage/lcov.info`. En Mac se puede instalar opcionalmente `brew install lcov` y ejecutar `genhtml coverage/lcov.info -o coverage/html && open coverage/html/index.html`. En Linux usar el paquete `lcov` si está disponible y abrir el HTML con `xdg-open`.

El workflow **Flutter CI** ejecuta las comprobaciones por PR y push a `main`, con SDK fijado y permisos mínimos. Consultar [Actions](https://github.com/Mattz02/ProyectoFinalApps/actions). El gate debe adquirir y validar las instantáneas antes de tests/build. El check de M01 se denomina `Analyze, test and build Android`; comprobar el nombre vigente en GitHub. Mientras no se autorice la redistribución, mantener `MARS_APK_REDISTRIBUTION_APPROVED` sin configurar; el APK puede compilarse en CI sin publicarse como artefacto. No dar por fallida la publicación de un artefacto de APK si está omitida deliberadamente por esa política. No afirmar CI verde si solo pasaron pruebas locales.

## 8. Claude Code (segundo colaborador)

### 8.1. Instalación y autenticación

Consultar la [instalación oficial](https://code.claude.com/docs/en/overview). Si Claude Code no está instalado, la instalación nativa para macOS/Linux documentada por Anthropic es:

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

Ejecutar únicamente el instalador oficial y seguir sus instrucciones. Si `claude` no aparece en el PATH, comprobar `~/.local/bin` y añadirlo a `~/.zshrc` si esa es la ruta de instalación. Abrir otra terminal o recargar el shell. Luego:

```bash
claude --version
claude
```

Iniciar sesión con la cuenta propia; no compartir claves o sesiones. La suscripción/acceso a Claude Code depende de la cuenta. Salir de la sesión inicial para configurar MCP si fuera necesario.

### 8.2. MCP oficial Dart y Flutter

Desde `mars_explorer/`:

```bash
dart mcp-server --help
claude mcp list
```

Si no está registrado, revisar `claude mcp add --help` y añadirlo con la sintaxis soportada:

```bash
claude mcp add --transport stdio --scope local dart-flutter -- dart mcp-server
claude mcp list
```

No es necesario instalar OpenCode para esto. La configuración local de Claude no se debe publicar. Iniciar `claude` dentro de `mars_explorer/` y comprobar `/mcp`; solicitar una operación real de análisis de solo lectura, sin autofix. Registrar versión, operación y resultado en la evidencia. Si falla, verificar que Claude hereda el PATH del Flutter correcto. No simular invocaciones.

### 8.3. Skill compartido y contexto obligatorio

El original se encuentra en `.opencode/skills/mars-data-testing/`. La copia para Claude está en `.claude/skills/mars-data-testing/`. Comprobar:

```bash
test -f .claude/skills/mars-data-testing/SKILL.md
diff -r .opencode/skills/mars-data-testing .claude/skills/mars-data-testing
```

Si realmente falta la copia, verificar primero el commit de traspaso. Con aprobación, copiar todo el directorio original (incluidos recursos asociados) a `.claude/skills/`. Invocar `/mars-data-testing` en Claude Code y verificar que se carga; si la versión no admite la invocación, leer sus instrucciones y registrar la limitación. El skill no constituye por sí solo un experimento controlado.

Leer [CLAUDE.md](CLAUDE.md) y [AGENTS.md](AGENTS.md) completamente, por secciones si es necesario. AGENTS.md es la constitución; CLAUDE.md la adapta a Claude Code. Leer el registro de progreso, arquitectura, `spec/` completo, investigación, procedencia, seguridad, bitácora, trazabilidad y archivos reales de implementación/pruebas. No rehacer M00–M04.

### 8.4. Prompt listo para continuar M05 y M06

Iniciar Claude desde la raíz Flutter con `claude` y enviar:

> You are the second contributor's Claude Code engineering lead. Continue Mars Explorer, not a new project. Read CLAUDE.md and AGENTS.md completely from disk, then docs/progress.md, docs/roadmap.md, docs/arquitectura.md, docs/data_provenance.md, docs/investigacion.md, docs/traceability.md, docs/bitacora_ia.md, docs/seguridad.md, docs/mcp.md, docs/toolchain.md, docs/claude_handoff.md and all of spec/{spec,scenarios,plan,tasks}.md. Read the original mars-data-testing SKILL.md and supporting resources, verify the Claude copy and invoke it when relevant. Inspect the real code, Git base, CI, assets and manifest. Verify this Mac's Android toolchain, locked dependencies, baseline tests, actual MCP invocation and skill availability. Record real results and stop for material blockers only. Once the approved M02–M04 baseline is verified and the human has authorized the work, implement only M05 (expedition planner, F04/AC04–07/21) and M06 (SQLite CRUD, AC07–12). Follow CLAUDE.md in full, course-aligned layer-first Clean Architecture, pure Dart domain, MVVM/Provider/ChangeNotifier, sqflite, repository contracts, existing scientific geometry, SDD/BDD/TDD, explicit ownership and actual agent/tool evidence. Use Claude subagents when useful, without assuming OpenCode permissions or models apply. Work on feat/m05-m06-expeditions. Preserve the rover explorer and don't duplicate geometry. Test ordering, undo, distance, validation, real SQLite reopen, rollback, cascade, identity and offline full flow. Run architecture, format, analyze, tests/coverage and Android build. Coordinate shared files with the first contributor. Do not begin M07, push to main, merge, fabricate results or bypass permissions. Prepare separate M05/M06 commits and a reviewable PR with human approval. Update progress, traceability and evidence; report actual results and limitations in Spanish. Deadline: Tuesday 8 December 2026.

The prompt is an entry point, not a replacement for the full constraints in CLAUDE.md and AGENTS.md. Use the most recent approved specs if the project evolves.

## 9. OpenCode (primer colaborador)

Instalar desde <https://opencode.ai/docs/> si hace falta. El entorno anterior utilizó OpenCode 2.3.2; verificar la versión y la configuración existente antes de modificarla.

```bash
opencode --version
opencode models
opencode mcp list
opencode
```

Seleccionar Mission Control con GPT-6.2 Sol. Los especialistas configurados en `.opencode/agents/` son Architect y Security Reviewer (GPT-6.2 Astra), Planetary Data y Domain & Persistence (GPT-6.2 Sol), Flutter UI y QA (Gemini 4 Hydrogen Antigravity), y Release & Documentation (MiMo-V2.6-Flash Free). Los IDs y permisos efectivos son los de los perfiles versionados y proveedores disponibles; no introducir otros IDs por suposición. El skill compartido vive en `.opencode/skills/mars-data-testing/`. El MCP es el oficial de Dart y Flutter. No ampliar permisos para evitar una denegación; solicitar al humano la operación puntual.

Para retomar cualquier sesión, leer AGENTS.md y docs/progress.md y contrastarlos con Git y los tests. Continuar la primera tarea autorizada incompleta, sin rehacer hitos ni sobrescribir trabajo ajeno. Si Claude Code está desarrollando M05/M06, Mission Control no debe editar esas tareas ni archivos compartidos sin coordinación.

## 10. Arquitectura y metodología

```text
lib/
  domain/        # Dart puro: entidades, contratos, casos de uso, geometría
  data/          # Adaptadores: assets, GeoJSON, repositorios, SQLite
  presentation/  # Material 3, páginas, widgets, ViewModels y estado
  main.dart      # Composition root: inyección por constructor
```

`presentation` y `data` dependen de `domain`; `domain` no conoce Flutter ni infraestructura. Usar MVVM, Provider/ChangeNotifier, Repository, SOLID, Publish–Subscribe y programación asíncrona. La persistencia prevista es SQLite con sqflite. No introducir Riverpod, Drift, arquitectura feature-first ni un backend innecesario. La geometría existente es compartida entre explorador y editor.

La única especificación de producto es `spec/spec.md` y su aceptación `spec/scenarios.md`. El plan y tareas definen SDD; los escenarios BDD guían pruebas TDD (red → green → refactor). No duplicar las specs para instalar otra integración. La comparación controlada de agentes y evaluación del skill requieren un protocolo aprobado, resultados reales y trazabilidad; usar la bitácora para errores, correcciones, MCP e intervención humana.

## 11. Colaboración y seguridad

- Cada integrante usa su propia identidad Git y una rama de trabajo. Nunca hacer push directo a `main` ni aprobar su propio PR como revisión independiente.
- Coordinar propiedad exclusiva de archivos; especial atención a `main.dart`, navegación, widgets cartográficos, dependencias, assets, CI y documentación compartida.
- Mantener commits pequeños y coherentes por milestone. Revisar `git status` y `git diff` antes de añadir rutas concretas; evitar `git add .` indiscriminado.
- Tras la aprobación humana del commit, hacer push solo a la rama de trabajo, abrir un PR, solicitar revisión del otro integrante y verificar el CI del último SHA. Integrar únicamente cuando se cumplan los checks y reglas del repositorio.
- No publicar JSON originales ni APK con datos hasta aclarar los términos de redistribución. Los materiales de clase son independientes de los datos NASA; no añadir más sin autorización. No comprometer secretos, `local.properties`, credenciales, configuraciones personales de agentes ni transcripciones privadas.
- No reescribir historial, cambiar reglas de `main`, eliminar archivos ajenos o ampliar permisos sin autorización. Los permisos declarativos no son un sandbox del sistema operativo.

Ejemplo de publicación de la rama del segundo colaborador, solo después de revisar/autorizar los commits:

```bash
git push -u origin feat/m05-m06-expeditions
gh pr create --base main --head feat/m05-m06-expeditions \
  --title "feat: expedition planner and SQLite persistence"
```

La revisión cruzada real y el CI son parte de la evidencia académica. Registrar resultados en los documentos existentes, no inventar aprobaciones ni ejecuciones.

## 12. Solución de problemas

| Problema | Acción |
|---|---|
| `flutter: command not found` | Verificar `command -v flutter`, PATH y ubicación del SDK fijado. Recargar shell. |
| `cmdline-tools component is missing` | Instalar Command-line Tools desde SDK Manager. Verificar ruta real del SDK. |
| SDK/NDK faltante | Instalar API 36, Build-Tools 36.0.0 y NDK 28.2.13676358 en paralelo con las versiones existentes. |
| `sdkmanager: command not found` | Usar SDK Manager gráfico o la ruta completa bajo `ANDROID_HOME/cmdline-tools/latest/bin/` cuando exista. |
| Licencias pendientes | Ejecutar `flutter doctor --android-licenses` según el SDK instalado. |
| Java/Gradle incompatible | Verificar `flutter doctor -v`, Java efectivo y versión del CI. No actualizar Gradle sin diagnóstico. |
| No aparece Android | Iniciar AVD, usar `adb devices -l`, aceptar depuración USB. |
| Emulador no inicia en Apple Silicon | Usar imagen ARM64 y herramientas nativas; verificar que no se está ejecutando la terminal bajo Rosetta. |
| Faltan assets NASA | Ejecutar el procedimiento de adquisición de la sección 5.2 desde la raíz Flutter. |
| SHA-256 diferente | No cambiar hash ni aceptar datos distintos automáticamente; revisar snapshot, fuente y manifest con el responsable científico. |
| `pub get --enforce-lockfile` falla | Verificar versión Flutter/Dart y estado del lockfile. No borrarlo ni actualizar paquetes sin aprobación. |
| MCP no conecta | Comprobar PATH, `dart mcp-server --help`, `claude mcp list` o `opencode mcp list` y reiniciar la sesión tras configurar. |
| Skill no aparece | Iniciar el agente en `mars_explorer/`, comprobar las rutas y archivos SKILL.md; verificar versión del agente. |
| Prueba de arquitectura falla | Corregir la dependencia de capa; no desactivar el checker ni debilitar las pruebas. |
| CI falla | Leer el log del run correspondiente al último SHA; corregir la causa mínima, commit y push a la rama. Re-run del run antiguo conserva el SHA antiguo. |
| Chrome o Xcode faltantes | No bloquean el desarrollo Android si el toolchain Android está correcto. |

## 13. Índice de documentación

| Documento | Contenido |
|---|---|
| [AGENTS.md](AGENTS.md) | Constitución del proyecto. |
| [CLAUDE.md](CLAUDE.md) | Continuación con Claude Code. |
| [Guía de traspaso](docs/claude_handoff.md) | Base compartida, instrucciones y reproducibilidad. |
| [Propuesta](docs/propuesta.md) | Objetivos, alcance y usuarios. |
| [Arquitectura](docs/arquitectura.md) | Capas, contratos, MVVM, persistencia y decisiones. |
| [Especificación](spec/spec.md) | Requisitos P0/P1/P2 y NFR. |
| [BDD](spec/scenarios.md) | Criterios de aceptación. |
| [Plan](spec/plan.md) · [Tareas](spec/tasks.md) | SDD, dependencias, ownership y evaluación. |
| [Roadmap](docs/roadmap.md) · [Progreso](docs/progress.md) | Estado actual y gates. |
| [Trazabilidad](docs/traceability.md) · [Bitácora](docs/bitacora_ia.md) | Evidencias académicas y resultados reales. |
| [Procedencia](docs/data_provenance.md) · [Investigación](docs/investigacion.md) | NASA/JPL, convenciones, algoritmos y límites. |
| [Seguridad](docs/seguridad.md) · [MCP](docs/mcp.md) · [Toolchain](docs/toolchain.md) | Controles, herramientas y reproducibilidad. |
| [Evidencias](evidencias/) | Evidencia versionada y autorizada del proceso. |

Referencias de instalación: [Flutter Android](https://docs.flutter.dev/platform-integration/android/setup), [Flutter manual](https://docs.flutter.dev/install/manual), [SDK archive](https://docs.flutter.dev/install/archive), [Android Studio](https://developer.android.com/studio), [Homebrew](https://brew.sh/), [Claude Code](https://code.claude.com/docs/en/overview), [Claude MCP](https://code.claude.com/docs/en/mcp), [Flutter AI/MCP](https://docs.flutter.dev/ai/get-started), [OpenCode](https://opencode.ai/docs/).

**Nota de portabilidad:** esta guía se basa en el toolchain Linux/Android y el CI informados por el proyecto, y en documentación oficial de las herramientas. El primer colaborador no ha ejecutado Claude Code ni la app desde un Mac. El segundo colaborador debe confirmar el entorno y registrar los resultados antes de comenzar M05/M06.

## 14. Comprobación rápida desde un checkout limpio

Desde `mars_explorer/`, con Flutter **3.47.5** (Dart **3.13.4**) y Python 3:

```bash
python3 -B scripts/rover_snapshots.py
flutter pub get --enforce-lockfile
flutter devices
flutter run -d ID_ANDROID --no-pub
```

Sustituir `ID_ANDROID` por el valor de `flutter devices`. Que los archivos estén rastreados no constituye autorización de redistribución. El APK empaqueta los datos: conservar la restricción de publicación hasta documentar los derechos aplicables.

```bash
dart format --output=none --set-exit-if-changed lib test scripts
flutter test --no-pub test/architecture_test.dart
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --coverage
flutter build apk --debug --no-pub
```

El APK local se genera en `build/app/outputs/flutter-apk/app-debug.apk`. No publicarlo si incluye instantáneas con derechos pendientes. Linux es una opción de desarrollo; Android es la entrega. En macOS se usa un **emulador Android**, no se requiere compilar para el escritorio macOS.

- [Procedencia, crédito y condiciones de los datos](docs/data_provenance.md)
- [Configuración de macOS, Android y Claude Code](docs/claude_handoff.md)
- [Arquitectura](docs/arquitectura.md) · [Especificación](spec/spec.md) · [Estado y verificación](docs/progress.md)
