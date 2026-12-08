# Progreso

## Recuperación de entrega — 8 dic. 2026

- `main` local y remoto coinciden en `dce6c82`; [PR #4](https://github.com/Mattz02/ProyectoFinalApps/pull/4) integrado y [CI de main](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47969451938) verde. La aplicación, configuración Android, assets y lockfile no difieren de `52a028d`.
- Los dos APK se verificaron contra sus manifiestos y hashes independientes y se copiaron fuera de Git a `~/MarsExplorer-Presentacion/APK`. El respaldo privado reconstruido está en `~/MarsExplorer-Recovery/mars-release-backup`. Se preservaron Trash, recuperación original, worktrees y stash.
- Android 17/AVD `Medium_Phone_API_37.0`: ventana de escritorio comprobada en X11. APK M07: detalle de Perseverance, cambio a Curiosity, guardado de dos rutas de 3 puntos, simulación, comparación, cierre/reapertura sin red, renombrar y editar una tercera ruta y cancelar/confirmar su eliminación. Se conservaron las dos rutas de referencia. No se repitió la prueba visual de zoom ni la verificación de TalkBack.
- Desde `main` pasaron `flutter pub get --offline --enforce-lockfile`, build Android debug y `flutter run --no-pub --no-resident -d emulator-5554`. Se reinstaló M07 después. No son mediciones nuevas de rendimiento ni un nuevo ensayo M08.
- Linux no apto para entrega: `fix/linux-sqlite` parte de `dce6c82`, sin cambios; el entorno denegó editar el `main.dart` de ese worktree. El sistema tiene `libsqlite3-0`, pero no se añadió ni verificó un adaptador FFI. No se cambió el código Android.
- [Guía](GUIA_EJECUCION_DEMO.md) y [auditoría](AUDITORIA_ENTREGA.md) preparadas para revisión humana. La acreditación, publicación de `v1.0`, licencia y redistribución requieren decisión humana. No se hizo push, merge ni publicación.

## Candidato local y recuperación M07–M09 — 7 dic. 2026 UTC

- **`READY_FOR_REVIEW` local para F10; M08/M09 no `DONE`.** Rama
  `feat/m07-mission-budget`, base integrada `2d626df`. Correcciones
  `f3d1cfa`, app `52a028d`. Se recuperó la preparación desde el checkout
  original sin modificar ese checkout, su rama, stash ni historial.
- **Respaldo antes de cambios:** verificación SHA-256 del release P0 como
  `mars-release-backup/MarsExplorer-P0-2d626df-release.apk`. Candidato M07
  y manifiestos de hashes en ese mismo directorio persistente. No publicado.
- **Recuperado:** cuatro parches comprobados y aplicados, incluido CI raíz;
  parche AC15 byte a byte y RED real (fallo de compilación antes del caso
  de uso). AC16 tuvo RED inicial y GREEN. F10: simulador, comparador, pruebas
  de interacción y semántica. F08 conserva retícula. El host denegó editar
  los perfiles; se verificaron los tres IDs Go y se invocaron explícitamente
  sin modificar perfiles, permisos ni usar Gemini.
- **[Evidencia nueva](../evidencias/M09-release-local.md):** 185/185 host,
  13/13 arquitectura, análisis y formato limpios; 15/15 SQLite Android.
  LCOV 88,0 % global / 94,6 % dominio. Cuatro hashes válidos en checkout
  y APK release instalado. Smoke offline completo con AC15/AC16, cinco
  arranques observados y cuatro cargas profile. TalkBack parcial en AVD:
  foco visible y servicio activo, sin audio ni recorrido completo. No
  extrapolar objetivo de rendimiento o accesibilidad a hardware.
- **[M08 experimento](agent_evaluation.md):** protocolo y alternativa
  aprobados. Custodia externa del holdout (hash y 30 casos), paquetes
  idénticos, instancias autenticadas y canarios efectivos aprobados.
  Primera ejecución: ambos se detuvieron al listar `/task` (8 s y 9 s).
  Repetición autorizada: A produjo código y su smoke público pasó (73 s);
  B delegó a los dos especialistas pero paró al denegarse a QA la lectura
  del manifiesto público `SHA256SUMS` (188 s); esa primera solución
  queda en cuarentena. En la corrida posterior `rerun-02`, los cuatro
  roles pasaron los canarios exhaustivos; A (51 s) y B (388 s)
  entregaron implementaciones y el wrapper público pasó en ambos.
  Entregas anónimas selladas y verificados los manifiestos externo e
  interno. No se accedió al holdout ni a la identidad de cada archivo.
- **Siguientes gates:** el supervisor transfiere solo los cuatro archivos
  sellados al portátil, ejecuta el holdout y comunica resultados por
  identificador anónimo. En paralelo: [revisión del candidato](cierre_m07.md),
  CI del nuevo SHA, derechos/licencia, validación física y
  grabación de presentación según [guion](../evidencias/M09-checklist-defensa.md).
  No publicar, aprobar ni fusionar automáticamente.
- **Checkpoint 8 dic. 00:26 UTC (7 dic. 19:26 Ecuador):** rama
  `feat/m07-mission-budget`, head `20738c0`, árbol limpio, 12 commits por
  delante de `origin/main` (`2d626df`); sin PR M07. El código de la app
  sigue idéntico al del APK verificado. La última corrida M08 terminó
  antes de agotarse la cuota de OpenAI: A 51 s y B 388 s, exit 0, sin
  eventos de cuota o error en los logs; las entregas selladas y su
  manifiesto de evidencia volvieron a verificar sus hashes. No hay
  procesos experimentales activos. Verificado por `opencode-go/glm-5.4`
  como Mission Control temporal, sin cambiar perfiles ni repetir pruebas
  de la app. `main` remoto sigue protegida en `2d626df`.
- **M08 cerrado (8 dic. 2026):** el supervisor evaluó a ciegas las dos
  entregas en un equipo separado y autorizó revelar el mapa. A =
  `submission-6e74d46cb2b526db`, B = `submission-16a49a1e5cba5d06`.
  Ambas: 30/30 y 30/30 en el holdout, arquitectura 4/4 y
  mantenibilidad 4/4, sin defectos reproducibles. La hipótesis de mayor
  corrección con orquestación **no se sostuvo** en esta tarea; A tardó
  51 s y B 388 s. En esta máquina se volvieron a verificar los
  manifiestos de ambas entregas y la identidad de los cinco archivos
  base. El experimento no se repitió. Ninguna entrega se integra en la
  aplicación. Limitaciones y consumo: [evaluación](agent_evaluation.md).
- **Pendiente externo:** revisión independiente y CI del PR de M07,
  modalidad y atribución con el docente, licencia y derechos de
  redistribución, publicación autorizada de `v1.0`, grabación y defensa.

## Histórico — revisión correctiva M05/M06

- **Actualizado:** 2026-12-07 UTC. **Estado del delta: `READY_FOR_REVIEW` local**, no `DONE`. Rama `fix/m05-m06-completion`, base `9e08ab73`, código verificado hasta `62eaabd`. M07 no iniciado.
- **F04/F05/F07 — AC07/08/09/21:** correcciones locales de fecha de modificación transaccional, bloqueo de edición y salida durante guardado con actualización de lista, continuidad de foco y entrada por teclado, validación en el repositorio contra la región de la instantánea verificada. Sin cambios de dependencia, esquema o datos.
- **Evidencia de ejecución:** [comandos, rojo/verde AC09 y resultados](../evidencias/M06-correcciones-locales.md). Android SQLite: AC09 **3/5 antes**, **5/5 después**, suite completa **15/15**. Host: **175/175** con cobertura, incluyendo arquitectura **12/12**; análisis fatal-info limpio, formato limpio y APK debug verificado. Hot restart confirmado por Flutter CLI en el AVD.
- **Pendiente:** revisar el delta y correr los checks del PR contra el SHA correctivo; el CI anterior no se transfiere. No se verificó TalkBack. En el APK corregido se verificaron ambos rovers sin red, pero el guion de UI no completó la creación; repetir el CRUD offline de AC12 completo con interacción manual. El smoke completo histórico corresponde al APK anterior.
- **Siguiente acción humana:** revisar los commits locales y la evidencia, decidir si incorporar el delta al PR #3 y verificar CI para ese árbol. No publicar el APK sin autorización; no iniciar M07 hasta integrar P0.

## Histórico — M05/M06 (segundo colaborador, Claude Code en macOS)

- **Actualizado:** 2026-12-07 UTC (6 dic. noche, America/Guayaquil).
- **Hito/tarea:** M05 (editor de expediciones, F04) y M06 (persistencia SQLite, F05). **Estado: `READY_FOR_REVIEW`** (falta CI remoto del PR y revisión humana del primer colaborador). No se inició M07.
- **Rama/base:** `feat/m05-m06-expeditions` desde `origin/main` `6798524` (merge del PR #2, M02–M04 integrados). Commits: `aaadcac` fix(data), M05, M06 y docs (ver PR).
- **IDs implementados:** F04 (AC04–AC07, AC21 del editor), F05 (AC07–AC12). AC12 completo verificado en APK sin red con cierre real ([evidencia](../evidencias/M05-M06-android-offline.md)).

| Check (local, macOS arm64, Flutter 3.47.5) | Resultado real |
|---|---|
| `flutter doctor -v` | Sin problemas: Android SDK 36.0.0, JBR 25.0.4.1, licencias aceptadas. |
| `python3 -B scripts/rover_snapshots.py` | Cuatro SHA-256 OK (tras restaurar CRLF de `M20_waypoints.json`, ver bitácora). |
| `flutter pub get --enforce-lockfile` | OK; `pubspec.yaml`/`pubspec.lock` sin cambios (ninguna dependencia nueva). |
| `dart format --output=none --set-exit-if-changed lib test scripts integration_test` | 56 archivos, 0 cambios. |
| `flutter test --no-pub test/architecture_test.dart` | 12/12. |
| `flutter analyze --no-pub --fatal-infos` | `No issues found!` |
| `flutter test --no-pub --coverage` | **159/159** (45 previas + 114 nuevas). LCOV global **2003/2398 = 83.5 %**; dominio **196/212 = 92.5 %**; data 232/351 = 66.1 % (el adaptador SQLite se ejerce en el dispositivo, no en LCOV host); presentación 1575/1835 = 85.8 %. |
| `flutter test integration_test/expedition_persistence_test.dart -d emulator-5554` | **13/13** en Android 16 (SQLite real: reapertura del mismo archivo, rollback por CHECK, cascada, FK, inyección literal, AUTOINCREMENT, apertura concurrente y recuperación). |
| `flutter build apk --debug --no-pub` | OK; APK final del flujo `46c3b495…7d88`, 155 MB, incluye los cuatro JSON con sus bytes fijados. |
| Flujo AC12 manual | Explorar ambos → crear → guardar → `am force-stop` + arranque en frío → abrir → editar → borrar, todo en modo avión; SQLite verificado en cada paso. |

- **Pendiente / límites:** CI remoto del PR; revisión del primer colaborador sobre los cambios aditivos en `rover_map.dart` y `explorer_theme.dart` (archivos compartidos); TalkBack real y NFR06 (perfil release) sin medir; las pruebas SQLite reales no corren en CI (no hay emulador y `sqflite_common_ffi` no está aprobado); el checker de arquitectura no limita paquetes externos en presentación (propuesta para el primer colaborador).
- **Siguiente acción:** revisión humana del PR y CI; después, autorización explícita para M07.

## Histórico previo (M00–M04)

- **Actualizado:** 2026-12-06 UTC.
- **Hito/tarea:** M02–M04 aprobados; traspaso local para M05/M06.
- **Estado:** M00/M01 `DONE`. M02–M04 **aprobados localmente** por el supervisor el 6 de diciembre, después de revisar funcionamiento, interfaz, ciencia y técnica. Su integración remota sigue pendiente. M05/M06 corresponden al segundo colaborador con Claude Code; esta sesión no los implementa.
- **Rama/base verificada:** `feat/m02-m04-rover-explorer`, creada directamente desde `6814045b9b222f7ea195ee6bd76e8901c03571cd`, merge verificado de [PR #1](https://github.com/Mattz02/ProyectoFinalApps/pull/1) en la rama remota `main`. CI exacto de `main`: [47679858600](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47679858600) `success`, artefactos `coverage-lcov` (15999744922) y `android-debug-apk` (16000606908); CI previo del PR [47677875283](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47677875283) `success`. No hubo push/merge del agente.
- **Protección actual:** ruleset `28877920` activo con PR, check estricto `Analyze, test and build Android`, bloqueo de force pushes y borrados, sin bypass. La consulta actual devuelve **0 aprobaciones requeridas**, frente a 1 observada antes. No se modificó la configuración; sugerir al supervisor confirmar si fue deliberado.
- **Corriente:** F01–F03 y partes aplicables de F06–F07 en Explorador, no editor/CRUD. Se separaron dominio Dart, adaptador local y aplicación Material 3. La condición completa AC12 (incluye expediciones) y AC20 de release siguen pendientes.
- **Contenido de la entrega:** manifiesto y adquisición verificada desde NASA, dominio/datos/presentación, tests y lockfile. Los cuatro originales y las capturas siguen en disco, fuera de Git por decisión humana; referencias universitarias sin cambios. `CLAUDE.md` y la skill de proyecto se comparten, sin settings personales. Ver [traspaso](claude_handoff.md). Sin CI remoto para esta rama.

## Verificación real de M01 — 2026-12-06 UTC

| Check | Resultado |
|---|---|
| `flutter pub get` y `flutter pub get --enforce-lockfile` | Ambos pasan localmente; cinco avisos de nuevas versiones incompatibles con constraints, sin actualizar por reflejo. El lock está rastreado en HEAD. |
| `dart format --output=none --set-exit-if-changed lib test scripts` | Sale 0; 5 archivos, sin cambios. |
| `flutter test --no-pub test/architecture_test.dart` | Primero 1 por checker ausente; primera implementación detectó fixture de prueba mal dirigido (1 caso). Tras corrección QA: 12/12 pasan, incluyendo evaluación real de `lib/`. |
| `flutter analyze --no-pub --fatal-infos` | Sale 0, `No issues found!` (1.2 s). |
| `flutter test --no-pub --coverage` | 13/13 pasan. `coverage/lcov.info` registra 24/24 líneas instrumentadas, solo `lib/presentation/app.dart`; no mide dominio ni cobertura del checker. |
| `flutter build apk --debug --no-pub` | Sale 0 (Gradle 89 s). APK local `build/app/outputs/flutter-apk/app-debug.apk`, 175252615 bytes, SHA-256 `9c22385fb8115b83f5df96860c80aec3ba261b5d7f8169419656392087efc9cb`. Advertencia Java de acceso nativo restringido sin fallo. No se instaló este APK M01. |
| `flutter run -d linux --no-pub` + hot restart | Se inició runner debug y confirmó `Restarted application in 478ms`; hot restart anterior vía MCP no tenía app conectada. Ver [MCP](mcp.md). |
| GitHub Actions: `Flutter CI`, run `47669653413` para `5144b5a` | Checkout, Java 25 y Flutter verificado por checksum pasaron. Paso Android falló con `sdkmanager: command not found` (127). Formato, arquitectura, análisis, pruebas/cobertura, APK y subidas se omitieron. API de artefactos: 0. |
| Corrección aplicada | La [imagen del runner](https://github.com/actions/runner-images/blob/ubuntu24/20261129.29/images/ubuntu/scripts/build/install-android-sdk.sh) instala `sdkmanager` en `cmdline-tools/latest/bin`. `45fa6f0` reemplaza únicamente la llamada por la ruta bajo `ANDROID_HOME`, sin cambiar paquetes ni versiones. Supervisor aplicó y publicó la corrección. |
| GitHub Actions: `Flutter CI`, [run 47677875283](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47677875283) para `45fa6f0` | `success`: SDK Android y resolución con lockfile, formato (5 archivos, 0 cambios), arquitectura **12/12**, análisis sin hallazgos, pruebas **13/13**, cobertura y compilación de `app-debug.apk`. Check completado 17:19:13 UTC. |
| Artefactos remotos | [`coverage-lcov`](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47677875283/artifacts/15999668196) descargado e inspeccionado: **24/24** líneas instrumentadas, solo `lib/presentation/app.dart`. [`android-debug-apk`](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47677875283/artifacts/15999238471): API confirma subida, no expirado, **71 699 663 bytes** del contenedor; el APK remoto no se instaló ni se verificó su checksum interno. |
| GitHub y Git | Repo `PUBLIC`, `viewerPermission: ADMIN`. El supervisor activó `Protect main` (ruleset `28877920`) para la rama por defecto y sin bypass. La API confirmó `main` protegida, 1 aprobación, descarte de aprobaciones obsoletas, bloqueo de borrados/force push y check estricto `Analyze, test and build Android` (GitHub Actions). El PR #1 conserva CI verde y requiere revisión. Las 16 referencias ya rastreadas no se modificaron. |

## Commits aprobados y PR M01 fusionado

1. `42a1069` — documentación y evidencia M00.
2. `1a966ff` — fundamentos y lockfile, pruebas y evidencia local M01.
3. `5144b5a` — workflow raíz instalado por supervisor y su borrador de revisión.
4. `45fa6f0` — corrección de una línea a `sdkmanager`, publicada por el supervisor.

Tras la denegación del host y sin ampliar permisos, el supervisor publicó y abrió manualmente el [PR #1](https://github.com/Mattz02/ProyectoFinalApps/pull/1). GitHub reporta `MERGED` el 6 dic. a las 17:33:43 UTC, commit `6814045`. El escaneo acotado del índice no detectó patrones comunes de credenciales; no se cambiaron referencias. El agente no cambió settings.

## Checkpoints técnicos del ciclo M02–M04

| Hito | Evidencia local y límites |
|---|---|
| M02 | Los cuatro originales oficiales respondieron HTTP 200; [procedencia](data_provenance.md) explica CRS, cotejos PDS y límite de redistribución. El script offline verificó tamaños, SHA-256, conteos y geometrías. Pruebas del parser quedaron rojas al faltar implementación; tres adversariales fallaron sin guardas y luego `rover_assets_test.dart` pasó **6/6**, incluyendo ambos snapshots y error tipado. |
| M03 | Haversine y equirectangular local; [investigación](investigacion.md) documenta valores independientes y límites, y por qué no se usa el ráster de MMGIS. Arquitectura + parser + geometría pasaron **31/31** focalizadas antes del UI. |
| M04 | Explorador con proveedor y adaptador offline. Se corrigieron el desbordamiento de la leyenda a 2× y la selección en la prueba con un ítem parcialmente visible. AC01–04 y recuperación de datos AC11 verificados en el alcance Explorador. Para AC21 se probaron pantalla compacta 360×640 a 2×, lista y etiquetas/no color; falta comprobar TalkBack y la ruta completa con teclado/editor. |
| Regresión final | `dart format --output=none --set-exit-if-changed lib test scripts`: 24 archivos sin cambios; `flutter analyze --no-pub --fatal-infos`: sin hallazgos; `flutter test --no-pub --coverage`: **45/45**, LCOV **1 053/1 217 (86.5%)** global y **55/60 (91.7%)** dominio. `analyze_files` Dart MCP en `lib/` y pruebas de assets/UI: `No errors`. |
| Android y Linux | APK debug SHA-256 `bc9cefd4415ac2382ad7f6469b506f3af00c7da01ee4dc65954f96ffda9229cf`; el ZIP confirma exactamente cuatro capas y manifiesto. Emulador API 37: modo avión y Wi-Fi apagado, arranque en Perseverance, cambio a Curiosity y detalle `2_0` confirmado. Se restauró conectividad. Hot restart Linux de la revisión final: **760 ms** (no tiempo de arranque frío). |

Capturas locales excluidas de Git: `evidencias/M04-perseverance-android.png`, `evidencias/M04-curiosity-android.png` y `evidencias/M04-curiosity-detail-android.png`. Un intento tras reinstalación detectó `PackageUpdateActivity` en primer plano; se ocultó esa pantalla del SO y se hizo un arranque frío, sin reinstalar ni cambiar el APK. El `TotalTime` de Activity Manager fue 2 959 ms en ese arranque debug: no equivale a tiempo hasta mapa interactivo ni al perfil de cinco arranques de NFR06.

## Verificación de traspaso

- Repetición final en Linux: manifest y datasets válidos; `flutter pub get --enforce-lockfile`, formato, arquitectura **12/12**, análisis sin hallazgos y suite **45/45**. LCOV **1 053/1 217** global y **55/60** dominio. Pasaron compilaciones Android debug (SHA-256 `4adb6d3c82f74766a6a7be2c810249047754d89a7e74db620075095d28473f97`) y Linux debug. La nueva compilación no se reinstaló; el smoke offline de arriba corresponde al APK anterior.
- `cmp` confirmó identidad exacta de las dos skills (SHA-256 `bd50903824b6dd63e6ef0a0c35b6efd66dfbe0f0f17d07f2da27dfaaa96521b8`). Revisión estática de portabilidad: no se detectaron rutas de Linux dentro de `lib/`, `test/` o `scripts/`; `android/local.properties` contiene rutas personales e Git lo ignora. Verificada la publicación del SDK Flutter 3.47.5 para macOS arm64/x64; ni Claude Code ni macOS fueron ejecutados.
- El host denegó editar `.github/workflows/ci.yml` y `CLAUDE.md`. El [parche manual](../evidencias/M04-ci-and-claude-setup.patch) pasó `git apply --check`. El CI propuesto adquiere los datos antes de pruebas/build y permite subir cobertura; no sube un APK con datos salvo autorización mediante `MARS_APK_REDISTRIBUTION_APPROVED=true`. El CI remoto no está ejecutado; no publicar la rama hasta aplicar el parche de forma autorizada. El README y la guía ya contienen los comandos de adquisición, y el parche los añade literalmente a `CLAUDE.md`.

## Verificación real de M00 (histórica)

| Acción | Resultado |
|---|---|
| Lectura completa `AGENTS.md` v1.2.0 en secciones acotadas; inventario y revisión de referencias locales | Verificadas diapositivas seleccionadas de Semanas 5–7 y partes de `Proyecto_Final.pdf`, pp. 2–7; citas en [arquitectura](arquitectura.md). |
| `flutter analyze --no-pub --fatal-infos` | Salida 0, `No issues found!` (1.2 s). |
| `flutter test --no-pub --reporter expanded` | Salida 0, 1/1, `Counter increments smoke test`. No son tests de aceptación de Marte. |
| `git diff --exit-code HEAD -- lib test android linux pubspec.yaml opencode.jsonc .opencode AGENTS.md references` | Sin diferencias rastreadas para esos paths. |
| `git diff --check` y comprobación puntual con Python sobre `docs/*.md` y `spec/*.md` | Salida 0; 11 archivos sin espacios finales y con destinos locales existentes; IDs F01–F16 y AC01–AC21 coinciden con AGENTS. No demuestra aceptación funcional. |
| `git check-ignore -v --no-index references/course/future-material.pdf` | Regla `/references/` coincide. `git ls-files -- references` sigue enumerando 16 archivos. |
| `git check-ignore -q pubspec.lock`; `git ls-files --error-unmatch pubspec.lock` | Salidas 1 (no ignorado) y 1 (no rastreado), respectivamente; verificar el tracking cuando se incluya en PR. |
| `specify --version`; `specify integration status` | 1.2.0, CLI disponible; el árbol carece de `.specify/`. No se ejecutó `init`. Flujo equivalente en [plan](../spec/plan.md). |
| Subagentes / API de sesión | Terminados Release Docs, Security Reviewer y la revisión de borrador de Architect; roles/modelos y correcciones en [bitácora](bitacora_ia.md). |
| APK/emulador/Linux | Supervisor confirma compilación y ejecución del scaffold; no se lanzó otra build ni se replicó el smoke en M00. No es evidencia de AC12/AC20 ni de CI. |

No hay enlace de PR/CI de M00. Evidencia previa: [auditoría de entorno](../evidencias/multi-agent-environment-report.md); la eliminación de la carpeta obsoleta quedó resuelta y aceptada (122 equivalencias; 121 idénticas). No restaurar. No hubo cambios Dart/Flutter que requirieran hot reload.

## Bloqueos y reanudación

1. **M00 aprobado:** preservar [spec/BDD](../spec/spec.md), [arquitectura](arquitectura.md), [tareas/ownership](../spec/tasks.md) y plan de evidencia. Modalidad y acceso docente aún por formalizar.
2. **M02–M04:** smoke Android y aprobación humana concluidos. Commits locales separados por ingesta, cartografía, Explorer y traspaso. No publicar JSON o APK con derechos pendientes; el supervisor puede aplicar el parche y el segundo colaborador puede empezar desde el bundle de código sin esperar al PR. Alternativa PDS no adoptada.
3. **Ensayos avanzados:** propuesta comunicada: base `6814045`, 30 min por brazo de orquestación, 15 min por brazo de skill; no ejecutar sin aprobar base/presupuesto y congelar holdout custodiado por humano. La invocación real de la skill durante QA no es un ensayo controlado.
4. **Referencias:** la decisión humana separa las presentaciones universitarias (derechos pendientes, no añadir ni modificar sin aprobación, no bloquean desarrollo) de los recursos públicos NASA Space Apps (verificar por recurso procedencia, atribución y términos de redistribución). Las referencias existentes quedan intactas.
5. **M05–M06, al autorizar:** cerrar contratos de editor que reusan coordenada y Haversine, fijar validación, escribir pruebas para orden/undo y cálculo; después CRUD SQLite con transacciones, FK, cierre/reapertura real y rollback, antes de probar AC12 completo.
