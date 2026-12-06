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
