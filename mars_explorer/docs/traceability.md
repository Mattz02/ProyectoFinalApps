# Trazabilidad

Los nombres de tests nuevos y paths de implementación son **propuestos**, no pruebas existentes. Una celda «—» indica ausencia de PR/commit/evidencia en esa fila. AC de producto en [BDD](../spec/scenarios.md).

| Requisito | AC | Prueba/caso previsto | Implementación prevista | PR/commit | Evidencia / estado |
|---|---|---|---|---|---|
| F01 | AC01,02,11,12 | `test/data/rover_snapshot_test.dart`: manifiesto, ambos esquemas; `test/presentation/explorer_test.dart`: cambio de región | `assets/`, `lib/data/`, Explorer | — | Bloqueado por snapshots M02 |
| F02 | AC01–04,21 | `test/domain/projection_test.dart`: inversa; `test/presentation/explorer_test.dart`: gestos, selección, reset | `lib/domain/services/geometry/`, widgets del mapa | — | Propuesto |
| F03 | AC03 | `test/presentation/explorer_test.dart`: detalle accesible, ausente vs 0 | Explorer, modelo Waypoint | — | Propuesto |
| F04 | AC04–07,21 | `test/domain/expedition_test.dart`: Haversine/validación; `test/presentation/expedition_editor_test.dart`: orden, undo | casos de uso, editor | — | Propuesto |
| F05 | AC07–12 | `test/data/expedition_sqlite_test.dart`: rollback, cascade, reopen; `integration_test/offline_expedition_test.dart`: guardar→reabrir→editar→borrar | `lib/data/database/`, editor/lista | — | Propuesto |
| F06 | AC01,03–05,11 | `test/data/rover_snapshot_test.dart`: hash/convenciones; `test/domain/route_distance_test.dart`: oráculo analítico; `explorer_test.dart`: procedencia | manifiesto, dominio, Explorer y créditos | — | Sin verificación de NASA |
| F07 | AC11,12,21 | `test/presentation/explorer_test.dart` y `expedition_editor_test.dart`: estados, escalado y semántica; smoke Android | `lib/presentation/` | — | Propuesto |
| NFR01–06 | AC01–19,21 según cada NFR | Fixtures de fuente/rango, pruebas SQLite, integración offline, tamaños/frames instrumentados | ver [spec](../spec/spec.md) | — | Sin métricas o pruebas de producto |
| NFR07 | AC20 | `test/architecture_test.dart` + pipeline formateo/análisis/tests/APK | `scripts/architecture_check.dart`, [toolchain](toolchain.md), [workflow en la raíz](../../.github/workflows/ci.yml) | — | 12 verificaciones de arquitectura, 13 pruebas totales y APK debug local. Workflow instalado por supervisor; ejecución remota y AC20 pendientes. |
| F08–13 | AC13–19 | BDD opcionales; paths se fijan al activar | Según arquitectura | — | No implementadas |
| F14–16 | por derivar | Diseño y BDD antes de implementar | Según arquitectura | — | No implementadas |

## Rúbrica académica (Proyecto_Final.pdf, pp. 2–7)

| Requisito | Aceptación/gate | Prueba / artefacto | PR/commit | Evidencia y estado |
|---|---|---|---|---|
| Ciclo y proceso (20) | M00, M08; aprobación antes del código | Propuesta, AGENTS, spec/BDD/plan/tareas, PR pequeños, bitácora con ≥3 errores reales corregidos | — | Borradores M00; revisión, trazas de PR y más evidencia pendientes |
| Funcionalidad/arquitectura (20) | AC01–12/21 | [Arquitectura](arquitectura.md), fronteras y flujo persistente, pruebas de sustitución | — | Diseño; no app de Marte todavía |
| Calidad/automatización (15) | AC20 y AC12 | Evidencia roja/verde/refactor, formato, linter, cobertura, full-flow, CI por PR, APK y protección de rama | — | Scaffold verificado; resto pendiente |
| Agentes/interoperabilidad (15) | M01 y M08 | `docs/mcp.md`, `docs/agent_evaluation.md`, runs controlados y revisión humana | `c121c07` (perfiles) | [Informe previo](../evidencias/multi-agent-environment-report.md) y [bitácora](bitacora_ia.md): invocaciones reales, sin evaluación controlada |
| Seguridad (10) | M08/09 | [Plan de amenazas](seguridad.md), `.env.example`, revisión dependencias/secretos/permiso, validación, pruebas de controles | — | Denegación de escritura fuera de la app respetada; supervisor instala el workflow revisado. Sin garantía de sandbox ni hardening completo. |
| Investigación (10) | M02/03/08 | `docs/investigacion.md`: CRS, Haversine, proyección, pruebas independientes y límites, resultados/PR reales | — | Hipótesis definidas; faltan datos/resultados |
| Documentación/defensa (10) | M09 | README y créditos, retrospectiva, release v1.0, presentación/demo/respaldos, defensa individual | — | No entregados |
| Acceso, equipo, licencias | M00/M01 y M09 | Repo público o acceso profesor; commits/PR/revisiones auténticos, o modalidad solo aprobada; licencia del producto y términos de terceros | — | Acceso, modalidad y derechos no verificados |

## Referencias de clase → evidencia planeada

Semanas 1–2: supervisión y diferencia vibe/agéntica → bitácora + verificación del humano; 3: Git/PR → historial y checks; 4: asincronía/JSON → parser, ViewModels y `docs/api.md`; 5 (8–22) y 6 (5, 7–15, 18–26, 33–34): POO, capas, SOLID, MVVM, Publish–Subscribe y SQLite → [arquitectura](arquitectura.md), check de imports y tests DB; 7 (8–18, 23–31): SDD → `spec/` único; 8 (4–12, 15–22): BDD/TDD → casos, evidencia red/green/refactor; 9 (4–15): CI → workflow/APK; 10: MCP → traza y frontera; 11 (8–12): orquestación → contratos y comparación (no A2A/A2UI); 12: Skills → carga y comparación; 13 (4, 13–18) y 14 (7–8, 14–15, 19, 22): guardrails, seguridad y HITL → amenazas, ensayos autorizados, aprobación. Los nombres exactos se registran en AGENTS §3.1 y se citan en el artefacto correspondiente; esto no afirma que todas las técnicas estén implementadas.
