# Progreso

- **Actualizado:** 2026-12-06 UTC.
- **Hito/tarea:** M01 — fundamentos, reproducibilidad, verificación arquitectónica y CI/CD.
- **Estado:** M00 `DONE` por aprobación humana explícita del 6 de diciembre (spec, arquitectura, BDD, ownership, roadmap y evaluación). M01 `READY_FOR_REVIEW` localmente: baseline verde y workflow instalado por el supervisor. Gate remoto pendiente de autorización de commits/push/PR y de observar un run real; M01 aún no está `DONE`.
- **Rama/base/HEAD verificado:** `chore/m01-foundations`, `c9e8559194cde154c185abf4b1bff34824067cac`. Sin push ni merge.
- **Requisitos implementados:** ninguno F01–F16. NFR07/AC20 parcial (guard y baseline local; no checkout de release ni CI). El contador se movió byte a byte a presentación, dejando `main.dart` como raíz; no se crearon capas vacías ni casos de uso ficticios.
- **Cambios sin commit M00:** docs y `spec/` aprobados y auditoría previa en `evidencias/`. **M01:** `.env.example`, correcciones de `.gitignore`, `pubspec.yaml`, `pubspec.lock` (staged, verificado con `git ls-files` y sin diferencias contra el índice), `lib/main.dart`, `lib/presentation/app.dart`, `test/widget_test.dart`, `test/architecture_test.dart`, `scripts/architecture_check.dart`, docs de toolchain/MCP/CI/NASA y actualizaciones de roadmap, seguridad, trazabilidad y bitácora. El supervisor instaló `.github/workflows/ci.yml` en la raíz; permanece sin commit. No se modificaron SDKs, plataformas, AGENTS ni perfiles.

## Verificación real de M01 — 2026-12-06 UTC

| Check | Resultado |
|---|---|
| `flutter pub get` y `flutter pub get --enforce-lockfile` | Ambos pasan; cinco avisos de nuevas versiones incompatibles con constraints, sin actualizar por reflejo. El lock está en el índice y coincide con el archivo local. |
| `dart format --output=none --set-exit-if-changed lib test scripts` | Sale 0; 5 archivos, sin cambios. |
| `flutter test --no-pub test/architecture_test.dart` | Primero 1 por checker ausente; primera implementación detectó fixture de prueba mal dirigido (1 caso). Tras corrección QA: 12/12 pasan, incluyendo evaluación real de `lib/`. |
| `flutter analyze --no-pub --fatal-infos` | Sale 0, `No issues found!` (1.2 s). |
| `flutter test --no-pub --coverage` | 13/13 pasan. `coverage/lcov.info` registra 24/24 líneas instrumentadas, solo `lib/presentation/app.dart`; no mide dominio ni cobertura del checker. |
| `flutter build apk --debug --no-pub` | Sale 0 (Gradle 89 s). APK local `build/app/outputs/flutter-apk/app-debug.apk`, 175252615 bytes, SHA-256 `9c22385fb8115b83f5df96860c80aec3ba261b5d7f8169419656392087efc9cb`. Advertencia Java de acceso nativo restringido sin fallo. No se instaló este APK M01. |
| `flutter run -d linux --no-pub` + hot restart | Se inició runner debug y confirmó `Restarted application in 478ms`; hot restart anterior vía MCP no tenía app conectada. Ver [MCP](mcp.md). |
| CI | `cmp` confirma que [el archivo raíz](../../.github/workflows/ci.yml) instalado manualmente y [el borrador](ci.workflow.yml) son idénticos. SHA-256 `83adbfa4409b4c722a81dc2ca90676d31450e499f3ef005d30e909428a027b29`. Verificados YAML, eventos, ruta, permiso y SHAs de Actions, y sintaxis `bash -n` de siete pasos. API GitHub: `actions/workflows` reportó cero; PRs y runs de `chore/m01-foundations` devolvieron `[]`. |
| GitHub y Git | Repo `PUBLIC`, `viewerPermission: ADMIN`; `main` no protegido y sin checks/rules. 16 referencias ya rastreadas en `origin/main`. Ignore comprobado para nuevas referencias, `.env` y material de firma; `.env.example` no ignorado. `git diff --check HEAD` sin hallazgos. |

## Plan de commits y PR

En `chore/m01-foundations`, separar: (1) `docs(m00): record approved specification and evidence` — propuesta, arquitectura, roadmap, `spec/` e informe previo; (2) `chore(m01): pin Flutter dependencies and verify architecture` — lockfile, fundamentos, pruebas, higiene, bitácora, estado y trazabilidad acumulados; (3) `ci(m01): validate Flutter and build Android` — workflow raíz y copia del borrador revisado para reproducir la comparación. [Cuerpo del PR](../evidencias/M01-pr-draft.md), base `main`. No se crearon commits ni se subió la rama. No publicar el PR sin decisión humana sobre las referencias y autorización explícita de push a la rama **no** `main`. Tras crear el PR, verificar el run, el nombre real del check y ambos artefactos. Recomendar revisión obligatoria por PR y exigir ese check una vez registrado, sin modificar settings.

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
2. **M01:** instalación manual completada, sin ampliar permisos. Esperar autorización de commits, push y PR; no cerrar el gate sin run real. Pendiente decidir protección y checks requeridos.
3. **M02:** dos respuestas preliminares de Perseverance; faltan los GeoJSON directos de Curiosity o aprobación de alternativa JPL PDS. Para ambos faltan snapshots empaquetables, términos, CRS/unidades y controles verificados. No crear parser con mapeo inventado. Ver [inventario](m02_sources.md); humano congela holdout y presupuesto antes de ensayos.
4. **Publicación:** no confirmar redistribución hasta consulta y autorización; 16 referencias ya rastreadas. [Resolución propuesta](seguridad.md). Ni el ignore ni un PR de retiro borran historial.
