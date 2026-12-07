# Trazabilidad

Los nombres de tests nuevos y paths de implementación son **propuestos**, no pruebas existentes. Una celda «—» indica ausencia de PR/commit/evidencia en esa fila. AC de producto en [BDD](../spec/scenarios.md).

| Requisito | AC | Prueba/caso previsto | Implementación prevista | PR/commit | Evidencia / estado |
|---|---|---|---|---|---|
| F01 | AC01,02,11,12 | `test/data/rover_assets_test.dart`, `test/data/geojson_parser_test.dart`, `test/presentation/rover_explorer_test.dart` | `assets/`, `lib/data/`, Explorer | rama local desde `6814045` | Dos originales por rover, smoke local de ambos. AC12 completo requiere expediciones (M06). |
| F02 | AC01–04,21 | `test/domain/mars_geometry_test.dart`, `test/presentation/rover_explorer_test.dart`: inversa en dos viewports, gestos y selección | `lib/domain/services/geometry/mars_geometry.dart`, `lib/presentation/widgets/rover_map.dart` | rama local desde `6814045` | Retícula orientada, zoom/pan/reset y escala aproximada. Sin verificación de mapa base F08. |
| F03 | AC03 | `test/presentation/rover_explorer_test.dart`, fixture 0 vs ausente y selección desde lista | Explorer, `RoverWaypoint` | rama local desde `6814045` | Elevación y sol reportados, total de Curiosity no mostrado; [procedencia](data_provenance.md). |
| F04 | AC04–07,21 | `test/domain/expedition_domain_test.dart` (distancias con oráculos analíticos, región, validación), `test/domain/expedition_save_test.dart`, `test/domain/expedition_security_regression_test.dart`, `test/data/planning_region_snapshot_test.dart` (oráculo Python sobre los GeoJSON), `test/presentation/expedition_editor_viewmodel_test.dart` (añadir/quitar/reordenar/invertir/deshacer, 200/201), `test/presentation/expedition_editor_page_test.dart` (toque→coordenada `1e-6°`, arrastre y pellizco no añaden, diálogo de coordenadas, descarte, 360×640 a 2×) | `lib/domain/{entities/expedition,entities/planning_region,usecases/*expedition*,usecases/calculate_route_distance}.dart`, `lib/presentation/{viewmodels/expedition_editor_viewmodel,pages/expedition_editor_page,state/expedition_messages}.dart`, overlay aditivo en `widgets/rover_map.dart` | `feat/m05-m06-expeditions` (commit M05) | Rojo `+0 -33` → verde; suite 159/159; [APK offline](../evidencias/M05-M06-android-offline.md). `READY_FOR_REVIEW`. |
| F05 | AC07–12 | `integration_test/expedition_persistence_test.dart` (13, SQLite real en Android), `test/data/expedition_repository_impl_test.dart`, `test/presentation/expeditions_{viewmodel,page}_test.dart` | `lib/data/{database/app_database,models/expedition_model,datasources/expedition_sqlite_datasource,repositories/expedition_repository_impl}.dart`, `lib/presentation/{viewmodels/expeditions_viewmodel,pages/expeditions_page,pages/home_shell,pages/expedition_navigation,mars_explorer_app}.dart`, `lib/main.dart` | `feat/m05-m06-expeditions` (commit M06) | 13/13 en emulador; flujo AC12 con `force-stop` y SQLite inspeccionado ([evidencia](../evidencias/M05-M06-android-offline.md)). CI remoto pendiente. `READY_FOR_REVIEW`. |
| F06 | AC01,03–05,11 | `rover_assets_test.dart`: hash y CRS; `mars_geometry_test.dart`: oráculos analíticos | manifiesto, dominio, Explorer y créditos | rama local desde `6814045` | [Procedencia](data_provenance.md) y [cotejo](investigacion.md) documentados. Derechos de redistribución de los cuatro archivos aún por confirmar. AC05 fuera del ciclo. |
| F07 | AC11,12,21 | `rover_explorer_test.dart`: error visible, vacío, reintento y 360×640 a 2×; smoke Android offline | `lib/presentation/` | rama local desde `6814045` | [Capturas APK](progress.md) y suite local 45/45. AC11 de DB, AC12 completo, accesibilidad del editor y desempeño medido de release pendientes. |
| NFR01–06 | AC01–19,21 según cada NFR | Fixtures, dos tamaños de viewport y 2×, validación fuente; SQLite/frames por implementar | ver [spec](../spec/spec.md) | rama local desde `6814045` | Navegación Explorer offline verificada localmente; no cumple por sí sola el flujo completo ni el objetivo de rendimiento de release. |
| NFR07 | AC20 | `test/architecture_test.dart` + pipeline formateo/análisis/tests/APK | `scripts/architecture_check.dart`, [toolchain](toolchain.md), [workflow en la raíz](../../.github/workflows/ci.yml) | [PR #1](https://github.com/Mattz02/ProyectoFinalApps/pull/1), `1a966ff`, `5144b5a`, `45fa6f0` | Tras corregir el fallo inicial de `sdkmanager`, [run 47677875283](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47677875283) verde: 12/12 arquitectura, 13/13 pruebas, análisis limpio y artefactos LCOV y APK debug. M01 listo para aprobación humana; AC20 de release pendiente. |
| F08–13 | AC13–19 | BDD opcionales; paths se fijan al activar | Según arquitectura | — | No implementadas |
| F14–16 | por derivar | Diseño y BDD antes de implementar | Según arquitectura | — | No implementadas |

El supervisor aprobó M02–M04 tras revisión funcional, visual, científica y técnica (06 dic. 2026). Las pruebas locales se repitieron antes del [traspaso](claude_handoff.md). El manifiesto y el script están incluidos; los originales y capturas no se rastrean. La aprobación local no acredita CI remoto nuevo, redistribución ni ejecución de macOS/Claude.

## Delta correctivo M05/M06

Resultados locales, pendientes de revisión humana y CI del SHA correctivo. [Comandos, red/green y límites](../evidencias/M06-correcciones-locales.md).

| Requisito | Aceptación | Pruebas | Implementación | Commit |
|---|---|---|---|---|
| F04/F05 | AC07 | `expedition_repository_impl_test.dart`, `expedition_editor_page_test.dart`, `expedition_persistence_test.dart` | `expedition_repository_impl.dart`, `validate_expedition.dart`, `expedition_editor_viewmodel.dart`, `main.dart` | `62eaabd` |
| F05 | AC08 | `expeditions_page_test.dart` (guardado diferido y lista); `expedition_persistence_test.dart` (cierre/reapertura) | `expedition_editor_page.dart`, `expedition_editor_viewmodel.dart` | `8f6eed2` |
| F05 | AC09 | `expedition_persistence_test.dart`, `expedition_sqlite_timestamp_test.dart` | `expedition_sqlite_datasource.dart` | `215c76e` |
| F04/F07 | AC21 | `expedition_editor_page_test.dart` (foco/selección, teclado y tamaños) | `expedition_editor_page.dart` | `b869a87` |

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
