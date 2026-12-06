# Bitácora de IA

## Verificación previa (2026-12-05, fecha local)

- **M00-VERIFY-ARCH / Architect / `openai/gpt-6.2-astra`** (`ses_db841bb9bffea1JznC1FnKV5xr`). Encargo: inventario de arquitectura respecto a AGENTS §4. El primer pase se detuvo por `docs/` ausente; Mission Control acotó la reanudación a archivos existentes, sin convertir la ausencia esperada en bloqueo. El segundo pase identificó el contador, ausencia de capas/Provider/sqflite y regresión 0→1.
- **M00-VERIFY-DATA / Planetary Data / `openai/gpt-6.2-sol`** (`ses_db841a37fffezudWF3iyoe2K1R`). Inventario de archivos para F01/F06; localizó la guía y no encontró payloads en `assets/`/`datos/`. No verificó NASA/CRS.
- **M00-VERIFY-QA / QA / `google/antigravity-gemini-4-hydrogen`** (`ses_db840b7e4ffedoyJwdJQemjhxi`). Derivación independiente de pruebas AC01–03/11/20, no ejecución. Propuso separar integridad de snapshot, parser, vista y fallo recuperable.
- **MCP/skill:** OpenCode 2.3.2, servidor `dart-flutter` 1.2.2 por stdio. `analyze_files` en `lib/main.dart` y `test/widget_test.dart`, `applyFixes: false` → `No errors`. Registry del proyecto encontró `mars-data-testing`; su herramienta cargó `.opencode/skills/mars-data-testing/SKILL.md`. Fuente: [informe previo](../evidencias/multi-agent-environment-report.md). No se reconstruye una llamada de M00 con estos resultados. El humano aprobó la verificación y luego confirmó build APK y ejecución del scaffold en Android/Linux.

## M00 — 2026-12-06 UTC, base `c9e8559`

Mission Control (`openai/gpt-6.2-sol`) único escritor. Ramas/sesiones hijas de análisis sin escritura:

| Encargo y rol | Sesión / modelo corroborado por metadatos de mensajes | Resultado, verificación y decisión |
|---|---|---|
| M00-DOCS-REVIEW, «mapeo académico y evaluación justa, solo información autorizada» | `ses_db6048dbcffevaS2mHIRGF81DY` · `opencode/mimo-v2.6-flash-free` (`default`) | Delegación completada; separar MCP verificado, experimentos pendientes y evidencia de supervisor. No recibió material académico bruto en el contrato. |
| M00-SEC, «revisar mínimo privilegio y publicación» | `ses_db602b8d0ffeEPkLEwvcQ8dmpe` · `openai/gpt-6.2-astra` (`default`) | Confirmó por inspección riesgo de referencias rastreadas, `grep` más amplio que `read` y lockfile excluido; no constató bypass ni divulgación. [Controles propuestos](seguridad.md). |
| M00-ARCH-CHECK, «revisar contratos del borrador» (tras redactar arquitectura/spec/BDD) | `ses_db841bb9bffea1JznC1FnKV5xr` · `openai/gpt-6.2-astra` (`default`) | Señaló AC06 ambiguo y AC08 sin observación explícita de refresco inmediato. Mission Control contrastó con AGENTS §9 y ajustó ambos. No se volvieron a delegar inventarios de datos ni QA previos. |

### Errores observados y correcciones

1. **Release Docs arrastró un estado obsoleto:** dio por pendientes los 122 borrados. El informe histórico sí describía ese estado, pero Git remoto y la decisión humana vigente ratificaron `c9e8559` como retiro de la carpeta anterior; no hay que restaurar archivos. Control aplicado: [progress](progress.md) distingue evidencia histórica de estado actual.
2. **Release Docs propuso `c9e8559` como base experimental:** ese commit no contiene spec/BDD M00. [Plan](../spec/plan.md) exige congelar una base posterior a aprobación con la misma spec/fixtures antes de ambos ensayos. No se ha ejecutado el experimento.
3. **Borrador de Mission Control AC06:** «cambian juntos» podía exigir una diferencia numérica al invertir una ruta. Architect mostró que los mismos arcos invertidos conservan el total; el BDD exige consistencia aunque el valor sea igual y propone la inversión como caso de regresión. **AC08** también se corrigió para exigir tanto refresco inmediato como reapertura real. No hay tests de regresión implementados para estas correcciones documentales.

No hay PR/commit de estos cambios aún. La verificación de esta bitácora no reemplaza la revisión humana del hito ni la evidencia de defectos y regresiones futuras.

## M01 — 2026-12-06 UTC, `chore/m01-foundations`

**Decisión humana real:** el supervisor aceptó M00 y autorizó M01, incluyendo preparación NASA de solo lectura y revisión de GitHub sin cambios de settings. No autorizó cambiar visibilidad, retirar referencias, publicar, mezclar ni implementar M02.

| Contrato | Sesión / modelo verificado | Aporte real |
|---|---|---|
| M01-ARCH: revisar fronteras y extracción mínima | `ses_db841bb9bffea1JznC1FnKV5xr`, `openai/gpt-6.2-astra` | Recomendó probar exports condicionales, rutas que escapan de `lib/` y ownership de `part`; confirmó que no se necesitan capas vacías. |
| M01-DEP: revisar contratos y dependencias | `ses_db5f76184ffelpKsbD3iMnvRk9`, `openai/gpt-6.2-sol` | Confirmó Provider, sqflite, path e integration_test como base de clase; no FFI ni DB aún; la compatibilidad se verificó localmente hasta compilación/especificación declarada. |
| M01-QA y FIX: un único archivo de tests independiente | `ses_db5f6b603ffeGxafVMcm2Kv3HX`, `google/antigravity-gemini-4-hydrogen` | Escribió `test/architecture_test.dart` antes del checker, corrigió un fixture y endureció la prueba de raíz/escape. |
| M01-CI: borrador sin escritura | `ses_db5f68da0ffeGu7RboB83h8UWj`, `opencode/mimo-v2.6-flash-free` | Propuso etapas y ruta real. Mission Control sustituyó placeholders por SHA verificados y prefirió el SDK oficial con checksum. El borrador citó ignore/SDK/protección históricos: se contrastaron con estado actual (lock rastreable, Android 36 y NDK presentes, rama no protegida). JDK 21 era propuesta no probada; el local seleccionó JBR 25, CI usa major 25. |
| M01-SEC: auditoría de permisos, dependencias y borrador | `ses_db602b8d0ffeEPkLEwvcQ8dmpe`, `openai/gpt-6.2-astra` | Señaló exposición pública y que un diff limpio por sí solo no prueba tracking; añadió recomendación de check `git ls-files`. No afirmó ejecución remota. |
| M01-SOURCES: cuatro fuentes oficiales sin escritura | `ses_db5f79391ffekoLqLZ78G4zf2U`, `openai/gpt-6.2-sol` | Perseverance responde; directos de Curiosity siguen sin confirmar; alternativa PDS y límites en [inventario](m02_sources.md). |

**Regresión QA real:** la primera ejecución esperada fue roja por checker ausente. La siguiente falló en una aserción: el export alternativo `../presentation/web_stub.dart` desde `lib/data/datasources/` seguía dentro de `lib/data/`. Se corrigió a `../../presentation/web_stub.dart` y se conservó la aserción de violación; después 12/12 arquitectónicas y 13/13 totales. No se debilitó ninguna regla para pasar el test.

**MCP M01:** llamadas reales de lectura de manifests y búsqueda en `sqflite_android`. Hot restart MCP no encontró app; se realizó reinicio local Linux. Configuración, alcance y limitaciones en [MCP](mcp.md). Sin invocación nueva de la skill ni evaluación controlada. No hay commits/PR de M01.

**Intervención humana M01 (2026-12-06 UTC):** el host denegó el intento de edición de `.github/workflows/ci.yml` en la raíz de Git. Mission Control no usó shell para eludir la denegación. El supervisor confirmó que revisó e instaló el archivo manualmente y ordenó detenerse antes de commit/push. Mission Control verificó con `cmp` que el archivo raíz coincide byte a byte con el borrador revisado. SHA-256: `83adbfa4409b4c722a81dc2ca90676d31450e499f3ef005d30e909428a027b29`. Ninguna ampliación de permisos, modificación de perfiles ni acción de publicación. Esto documenta un punto concreto de mínimo privilegio y revisión humana, no un sandbox ni un run remoto.

**Aprobación de commits y publicación acotada (2026-12-06 UTC):** el supervisor aprobó tres commits, push solo a `chore/m01-foundations` y PR borrador a `main`. Mission Control generó `42a1069`, `1a966ff` y `5144b5a`, verificó el manifiesto exacto de 27 paths y aplicó un escaneo acotado a patrones comunes de claves/tokens en el índice, sin coincidencias ni nuevos materiales académicos. `pubspec.lock` quedó confirmado en HEAD. El host denegó la llamada shell que incluía `git push`; no se eludió el control ni se lanzó `gh pr create`. La consulta posterior confirmó `main` remoto intacto, rama remota ausente y listas de PR/runs vacías. La publicación sigue a cargo del supervisor; no hubo nuevo subagente, cambio de permisos, merge ni ejecución de M02.

**Continuación humana M01:** el supervisor informó que publicó manualmente `chore/m01-foundations` y abrió el PR borrador contra `main`. El agente no utilizó una vía alternativa de publicación ni cambió permisos. El supervisor separó las referencias universitarias (sin cambios, derechos por confirmar; no bloquean desarrollo) de los recursos públicos NASA Space Apps (verificar procedencia, crédito y términos aplicables a cada archivo antes de distribuir).

**CI observado y corrección M01:** `gh pr view` confirmó [PR #1](https://github.com/Mattz02/ProyectoFinalApps/pull/1), `OPEN`, borrador y HEAD `5144b5a`. El [run 47669653413](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47669653413) llegó a instalar Flutter y falló con salida 127 en `sdkmanager`. La configuración de Mission Control había supuesto que la herramienta estaría en `PATH`. La receta oficial de la imagen exacta documenta su ubicación; se preparó un [parche de una línea](../evidencias/M01-ci-sdkmanager.patch) validado con `git apply --check` y `bash -n`. No se eludió la denegación de escritura en raíz ni se hizo commit, push, merge o bypass. La API devuelve 0 artefactos del run fallido. Pendiente de aplicación humana y nueva verificación, sin reejecutar auditorías ni delegar M02.

**Cierre de verificación M01 (2026-12-06 UTC):** el supervisor aplicó y publicó `45fa6f0`; `git show` confirmó el cambio de una línea y `gh pr view` que coincide con el HEAD actual del PR. `gh run view` verificó `success` para el [run 47677875283](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47677875283), con 12/12 verificaciones de arquitectura, 13/13 pruebas y APK debug compilado. La API confirmó ambos artefactos; al descargar LCOV se verificaron 24/24 líneas del contador. No se instaló el APK remoto, no se ampliaron permisos y no se cambió la protección de `main`. No se hizo push ni merge del agente, ni se inició M02.

## M02–M04 — 2026-12-06 UTC, base `6814045`

El supervisor aprobó M01 y autorizó el ciclo. Se verificaron merge del PR #1 y CI del commit fusionado, y se creó la rama `feat/m02-m04-rover-explorer` desde ese SHA. Las tareas independientes de lectura y datos se solaparon sin coedición; se transfirió un único turno de escritura a cada especialista o a Mission Control en esta copia de trabajo. Modelos verificados por metadatos de mensajes de OpenCode:

| Contrato | Agente / modelo | Sesión / resultado |
|---|---|---|
| M02-SOURCE | Planetary Data · `openai/gpt-6.2-sol` | `ses_db392da21ffeB4oQhm2oP9fAXT`: encontró configuraciones MMGIS oficiales de ambos rovers, documentó límites de CRS y cotejo con PDS; Mission Control descargó/verificó los cuatro originales. |
| M02-CONTRACT | Domain & Persistence · `openai/gpt-6.2-sol` | `ses_db392ab7fffeO5dRlIE1p3abnT`: entidades Dart puras, puerto y caso de uso, sin SQLite ni UI. |
| M02-03-TDD y QA2 | QA · `google/antigravity-gemini-4-hydrogen` | `ses_db3918e36ffeFEhQ4kt9ZOXQPz`: pruebas independientes de ingestión, geometría, estados y gestos. QA invocó `mars-data-testing` en el trabajo normal, no en ensayo controlado. |
| M02-PARSER / M03-GEOM | Planetary Data · `openai/gpt-6.2-sol` | `ses_db38f5074ffeFxE1s0tjvCd8qR`: parser y geometría; Mission Control verificó pruebas verdes y conectó assets. |
| M03-MAP / M04-UI | Flutter UI · `google/antigravity-gemini-4-hydrogen` | `ses_db38a19a1ffeiBWK4oLp31IxMP`: Explorador, tema, estado MVVM y mapa. Mission Control integró `main.dart` y verificó UX. |
| M02-03-CONVERGE | Architect · `openai/gpt-6.2-astra` | `ses_db388ef10ffefPjQ3XjLsbTSHo`: señaló CRS insuficientemente validado y corrupciones del mismo tamaño. |
| M02-SEC / FINAL | Security Reviewer · `openai/gpt-6.2-astra` | Primer intento `ses_db386f16cffePXRv9H78xIvR7Z` devolvió límite de uso del proveedor; `ses_db385d6bdffe055B6ykEfAWzH6` completó revisión y revalidación a solicitud humana. Señaló mapeo manipulable, listado amplio, symlinks y derechos no comprobados. |
| M02–04-EVIDENCE | Release & Documentation · `opencode/mimo-v2.6-flash-free` | `ses_db386c608ffeDWD1rAYy6lCLla`: consolidó conteos, limitaciones y evidencia diferida; Mission Control no trasladó resultados no comprobados. |

**Errores y correcciones reales:** (1) el adaptador de Mission Control admitía CRS genérico y alteración del mismo tamaño; (2) el manifiesto podía reinterpretar `sol` como `elev_geoid`. Tres casos adversariales reprodujeron el problema; se exigieron referencia y mapa de campos exactos y SHA-256 de bytes crudos antes del parseo. Se enumeraron cuatro assets exactos en `pubspec.yaml`. (3) Flutter UI introdujo desbordes de leyenda a 2×; QA los reprodujo, y restringir con `Flexible` permitió envolver la etiqueta manteniendo el tamaño de texto. En la prueba a 1× `scrollUntilVisible` no garantizaba que el centro del ítem quedara visible; se añadió `ensureVisible` sin cambiar las aserciones. El rótulo «odometría» se corrigió a distancia reportada, sin inferir método de medición. El script de restauración rechaza symlinks antes de escribir.

**MCP del ciclo:** análisis sin autofix de `lib/domain` y `lib/data` → `No errors`; `read_package_uris` de `crypto` y su licencia, y `rip_grep_packages` para corroborar la interfaz SHA-256. Se promovió a directa la versión **3.0.8** ya bloqueada; el lockfile solo cambió la categoría de dependencia. Consulta de advisories de pub.dev: 0 registros a la fecha, no garantía de seguridad. Ensayos comparativos pendientes de base, holdout y presupuesto aprobados explícitamente.

## Aprobación y traspaso M02–M04 — 2026-12-06 UTC

- El supervisor informó revisión personal funcional, visual, científica y técnica de M02–M04, los aprobó y autorizó cuatro commits locales (uno por hito y otro de traspaso). Designó al segundo colaborador para M05/M06 desde macOS con Claude Code y ordenó no implementarlos aquí.
- Tras revisar el índice del usuario, confirmó que los cuatro JSON se conservan fuera de Git hasta aclarar los términos. Las tres capturas originales se preservan también en disco y no se publican. Incluimos referencias, metadatos, hashes y el script portable. Se corroboró adquisición exacta en un directorio Linux sin snapshots. El script reporta checksum esperado/recibido y aborta sin modificar copias en caso de discrepancia.
- `CLAUDE.md` es consistente con `AGENTS.md` y la skill es una copia byte a byte, no una ejecución afirmada. El host denegó editar directamente el workflow raíz y `CLAUDE.md`; no se eludieron permisos. El parche manual validado prepara CI, limita la redistribución del APK y añade los comandos a `CLAUDE.md`. No se publicaron datos, se cambió CI remoto ni se inició M05/M06.
