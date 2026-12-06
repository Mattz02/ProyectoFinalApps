# Trazabilidad

Los nombres de tests nuevos y paths de implementación son **propuestos**, no pruebas existentes. Una celda «—» indica ausencia de PR/commit/evidencia en esa fila. AC de producto en [BDD](../spec/scenarios.md).

| Requisito | AC | Prueba/caso previsto | Implementación prevista | PR/commit | Evidencia / estado |
|---|---|---|---|---|---|
| F01 | AC01,02,11,12 | `test/data/rover_assets_test.dart`, `test/data/geojson_parser_test.dart`, `test/presentation/rover_explorer_test.dart` | `assets/`, `lib/data/`, Explorer | rama local desde `6814045` | Dos originales por rover, smoke local de ambos. AC12 completo requiere expediciones (M06). |
| F02 | AC01–04,21 | `test/domain/mars_geometry_test.dart`, `test/presentation/rover_explorer_test.dart`: inversa en dos viewports, gestos y selección | `lib/domain/services/geometry/mars_geometry.dart`, `lib/presentation/widgets/rover_map.dart` | rama local desde `6814045` | Retícula orientada, zoom/pan/reset y escala aproximada. Sin verificación de mapa base F08. |
| F03 | AC03 | `test/presentation/rover_explorer_test.dart`, fixture 0 vs ausente y selección desde lista | Explorer, `RoverWaypoint` | rama local desde `6814045` | Elevación y sol reportados, total de Curiosity no mostrado; [procedencia](data_provenance.md). |
| F04 | AC04–07,21 | `test/domain/expedition_test.dart`: Haversine/validación; `test/presentation/expedition_editor_test.dart`: orden, undo | casos de uso, editor | — | Propuesto |
| F05 | AC07–12 | `test/data/expedition_sqlite_test.dart`: rollback, cascade, reopen; `integration_test/offline_expedition_test.dart`: guardar→reabrir→editar→borrar | `lib/data/database/`, editor/lista | — | Propuesto |
| F06 | AC01,03–05,11 | `rover_assets_test.dart`: hash y CRS; `mars_geometry_test.dart`: oráculos analíticos | manifiesto, dominio, Explorer y créditos | rama local desde `6814045` | [Procedencia](data_provenance.md) y [cotejo](investigacion.md) documentados. Derechos de redistribución de los cuatro archivos aún por confirmar. AC05 fuera del ciclo. |
| F07 | AC11,12,21 | `rover_explorer_test.dart`: error visible, vacío, reintento y 360×640 a 2×; smoke Android offline | `lib/presentation/` | rama local desde `6814045` | [Capturas APK](progress.md) y suite local 45/45. AC11 de DB, AC12 completo, accesibilidad del editor y desempeño medido de release pendientes. |
| NFR01–06 | AC01–19,21 según cada NFR | Fixtures, dos tamaños de viewport y 2×, validación fuente; SQLite/frames por implementar | ver [spec](../spec/spec.md) | rama local desde `6814045` | Navegación Explorer offline verificada localmente; no cumple por sí sola el flujo completo ni el objetivo de rendimiento de release. |
| NFR07 | AC20 | `test/architecture_test.dart` + pipeline formateo/análisis/tests/APK | `scripts/architecture_check.dart`, [toolchain](toolchain.md), [workflow en la raíz](../../.github/workflows/ci.yml) | [PR #1](https://github.com/Mattz02/ProyectoFinalApps/pull/1), `1a966ff`, `5144b5a`, `45fa6f0` | Tras corregir el fallo inicial de `sdkmanager`, [run 47677875283](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47677875283) verde: 12/12 arquitectura, 13/13 pruebas, análisis limpio y artefactos LCOV y APK debug. M01 listo para aprobación humana; AC20 de release pendiente. |
| F08–13 | AC13–19 | BDD opcionales; paths se fijan al activar | Según arquitectura | — | No implementadas |
| F14–16 | por derivar | Diseño y BDD antes de implementar | Según arquitectura | — | No implementadas |

El supervisor aprobó M02–M04 tras revisión funcional, visual, científica y técnica (06 dic. 2026). Las pruebas locales se repitieron antes del [traspaso](claude_handoff.md). El manifiesto y el script están incluidos; los originales y capturas no se rastrean. La aprobación local no acredita CI remoto nuevo, redistribución ni ejecución de macOS/Claude.

## Rúbrica académica (Proyecto_Final.pdf, pp. 2–7)

| Requisito | Aceptación/gate | Prueba / artefacto | PR/commit | Evidencia y estado |
|---|---|---|---|---|
| Ciclo y proceso (20) | M00, M08; aprobación antes del código | Propuesta, AGENTS, spec/BDD/plan/tareas, PR pequeños, bitácora con ≥3 errores reales corregidos | — | Borradores M00; revisión, trazas de PR y más evidencia pendientes |
| Funcionalidad/arquitectura (20) | AC01–12/21 | [Arquitectura](arquitectura.md), fronteras y flujo persistente, pruebas de sustitución | — | Diseño; no app de Marte todavía |
| Calidad/automatización (15) | AC20 y AC12 | Evidencia roja/verde/refactor, formato, linter, cobertura, full-flow, CI por PR, APK y protección de rama | — | Scaffold verificado; resto pendiente |
| Agentes/interoperabilidad (15) | M01 y M08 | `docs/mcp.md`, `docs/agent_evaluation.md`, runs controlados y revisión humana | `c121c07` (perfiles) | [Informe previo](../evidencias/multi-agent-environment-report.md) y [bitácora](bitacora_ia.md): invocaciones reales, sin evaluación controlada |
| Seguridad (10) | M08/09 | [Plan de amenazas](seguridad.md), `.env.example`, revisión dependencias/secretos/permiso, validación, pruebas de controles | [PR #1](https://github.com/Mattz02/ProyectoFinalApps/pull/1) | Supervisor instala el workflow y hace push manual; el agente respeta las denegaciones correspondientes sin ampliar permisos. Sin garantía de sandbox ni hardening completo. |
| Investigación (10) | M02/03/08 | `docs/investigacion.md`: CRS, Haversine, proyección, pruebas independientes y límites, resultados/PR reales | — | Hipótesis definidas; faltan datos/resultados |
| Documentación/defensa (10) | M09 | README y créditos, retrospectiva, release v1.0, presentación/demo/respaldos, defensa individual | — | No entregados |
| Acceso, equipo, licencias | M00/M01 y M09 | Repo público o acceso profesor; commits/PR/revisiones auténticos, o modalidad solo aprobada; licencia del producto y términos de terceros | — | Acceso, modalidad y derechos no verificados |

## Referencias de clase → evidencia planeada

Semanas 1–2: supervisión y diferencia vibe/agéntica → bitácora + verificación del humano; 3: Git/PR → historial y checks; 4: asincronía/JSON → parser, ViewModels y `docs/api.md`; 5 (8–22) y 6 (5, 7–15, 18–26, 33–34): POO, capas, SOLID, MVVM, Publish–Subscribe y SQLite → [arquitectura](arquitectura.md), check de imports y tests DB; 7 (8–18, 23–31): SDD → `spec/` único; 8 (4–12, 15–22): BDD/TDD → casos, evidencia red/green/refactor; 9 (4–15): CI → workflow/APK; 10: MCP → traza y frontera; 11 (8–12): orquestación → contratos y comparación (no A2A/A2UI); 12: Skills → carga y comparación; 13 (4, 13–18) y 14 (7–8, 14–15, 19, 22): guardrails, seguridad y HITL → amenazas, ensayos autorizados, aprobación. Los nombres exactos se registran en AGENTS §3.1 y se citan en el artefacto correspondiente; esto no afirma que todas las técnicas estén implementadas.
