# Arquitectura de Mars Explorer

## Candidato local M07

`lib/main.dart` ensambla el repositorio de assets, una conexión SQLite
asíncrona compartida, los casos de uso y los proveedores. `lib/domain/`
permanece Dart puro; `lib/data/` adapta los JSON y SQLite; `lib/presentation/`
contiene las pantallas y ViewModels de `ChangeNotifier`. `lib/main.dart`
es el punto de composición, no una dependencia de las capas.

```text
Assets NASA/JPL → adaptador GeoJSON ──┐
                                    ├─→ dominio ← casos de uso ← ViewModel ← vista
SQLite con transacciones → adaptador ─┘
main.dart → implementaciones, inyección y MultiProvider
```

F10 (`52a028d`): `CalculateMissionBudget` recibe un total de ruta en km,
`CompareExpeditions` usa el cálculo Haversine existente para los dos registros
guardados y aplica los mismos supuestos. El formulario vive en un
`MissionBudgetViewModel` de sesión; no persiste, no modifica una expedición,
no introduce un repositorio y no cambia el esquema SQLite. La pantalla de
comparación resuelve los IDs a partir de la lista vigente, no usa la
posición ni el nombre como identidad. El verificador arquitectónico
(`f3d1cfa`) rechaza imports/exports de SQLite en presentación; es un análisis
estático de dependencias, no una demostración completa de SOLID.

## Contexto histórico — diseño inicial M00

En M00, `lib/main.dart` contenía el contador y su UI; `test/widget_test.dart`
comprobaba 0→1. El diseño histórico que sigue precedía a la implementación.

## Vistas de componentes y dependencias

```mermaid
flowchart LR
  Main["main.dart: composición"] --> UI["presentation: vistas + ViewModels"]
  Main --> Domain["domain: entidades, casos y puertos"]
  Main --> Data["data: adaptadores concretos"]
  UI --> Domain
  Data --> Domain
  Data --> Assets["Assets NASA/JPL verificados"]
  Data --> DB["SQLite local"]
```

Las flechas hacia capas son **imports**. El flujo en ejecución es `vista → ViewModel → caso de uso → puerto dominio → adaptador inyectado → fuente de datos`, y retorna entidades o fallos tipados. `main.dart` es la única raíz autorizada a montar implementaciones concretas de las capas. Verificación CI de imports/exports relativos y de paquete, incluidos exports indirectos y variantes condicionales; no certifica SOLID por sí sola.

| Capa | Responsabilidades | Prohibiciones |
|---|---|---|
| `domain` | Dart puro: entidades inmutables, validación, geometría/algoritmos científicos, puertos, casos de uso y fallos. | Flutter, Provider, SQLite, `path`, `dart:io`, accesos a archivos/APIs, DTO/JSON/SQL, imports externos a la capa de la app. |
| `data` | Fuentes de assets/SQLite, parser y modelos/DTO, mappers, repositorios concretos, traducción de fallos. | Referencia a presentación; devolver filas SQL/JSON/excepciones internas al dominio. |
| `presentation` | Material 3, vistas, navegación, estado y ViewModels; gestos y proyección a píxeles. | Imports a `data`, SQL/JSON, reglas científicas duplicadas, I/O en build/paint. |

## Contratos y estado

| Entidades/valores | Invariantes propuestas |
|---|---|
| `RoverId`, `MarsRegion`, `GeoBounds`, `GeoCoordinate` | Dos regiones con ID estable, extensión/convención validada, coordenadas canónicas finitas; no tipos Flutter. |
| `RoverWaypoint`, `RoverTraverse`, `DataProvenance` | ID fuente e identidad de rover/región; valores observados opcionales, unidades verificadas, segmentos ordenados y disjuntos; procedencia y limitaciones. |
| `Expedition`, `ExpeditionPoint` | ID estable, orden, nombre y región válidos, UTC; etiquetas y relación opcional a punto histórico. Coordenadas hipotéticas no heredan elevación medida. |
| `MissionBudget`, `MissionEstimate` (P1) | Supuestos finitos, cálculo reproducible, estado exclusivamente modelado. |

| Puerto (futuro; sin firmas congeladas) | Casos de uso y fallos |
|---|---|
| `RoverRepository` | Cargar por región, obtener snapshot tipado con trazado, puntos y procedencia; fallos fuente ausente/formato/referencia inválida. Selección de punto en el snapshot sin duplicar I/O. |
| `ExpeditionRepository` | Crear, listar, abrir, actualizar por ID y borrar; validar antes de escribir, identidad estable, fallo no encontrado/almacenamiento. Cálculo de tramos y validación son independientes de la DB. |
| `PhotoRepository` (P1) | Consultar metadatos y asset verificados por ID/filtros; ausencia explícita. Casos P1 adicionales: comparar presupuestos y exportar reporte sin duplicar cálculo. |

`ExplorerViewModel` carga la instantánea y gestiona rover/selección; un identificador de solicitud impide publicar resultados anteriores. `ExpeditionEditorViewModel` mantiene borrador inmutable, historial de deshacer, validación y guardado; la vista conserva cámara/foco locales. `ExpeditionsViewModel` lista y refresca tras escritura exitosa; el editor se limita a su ruta. `ChangeNotifier` publica carga/éxito/vacío/error vía `ChangeNotifierProvider`/`MultiProvider`. Las vistas observan con `watch`/`Consumer`, despachan con `read`, y los ViewModels reciben casos por constructor. Await para operaciones únicas; Streams solo para fuentes repetidas reales. Proteger concurrencia, descartar respuestas tras `dispose`, liberar listeners/controladores y no publicar duplicados de estado mutable.

### Fuentes, mapa y SQLite

`RoverAssetDataSource` lee bytes empaquetados; `GeoJsonParser` valida estructura y mantiene discontinuidades; mappers por rover solo tras inspeccionar los datos reales y documentar la política en M02. El repositorio transforma resultados/errores a entidades del dominio. El mapa usa `CustomPainter` dentro de `InteractiveViewer`; `TransformationController.toScene` deshace la cámara para hit-test. Dominio transforma coordenadas geográficas ↔ plano local, presentación plano ↔ píxeles con escala común y eje vertical invertido. En orden: base/retícula, recorridos, puntos, selección, ruta simulada, marcadores numerados, leyenda/controles. No hay servidor REST propio.

| Tabla SQLite v1 (propuesta) | Columnas / integridad |
|---|---|
| `expeditions` | `id INTEGER PRIMARY KEY` generado por SQLite; `name TEXT NOT NULL` validado (1–80 tras recorte); `region_id TEXT NOT NULL` restringida a IDs admitidos; `created_at_utc`, `updated_at_utc` como epoch ms UTC (`INTEGER NOT NULL`); `notes` opcional hasta 500 caracteres si se incorpora antes de cerrar v1. |
| `expedition_points` | `id INTEGER PRIMARY KEY`; `expedition_id INTEGER NOT NULL REFERENCES expeditions(id) ON DELETE CASCADE`; `position INTEGER NOT NULL CHECK(position >= 0)`, `UNIQUE(expedition_id, position)`; `latitude`, `longitude REAL NOT NULL` con rangos; `label` y `source_waypoint_id` opcionales. |

Un `AppDatabase` inyectado por app, con Future de apertura almacenado para coalescer accesos concurrentes, cierre inyectable en tests e intento recuperable tras fallo de apertura. `onConfigure` activa FK, `onCreate` v1, `onUpgrade` versionado cuando proceda. SQL parametrizado, lectura `ORDER BY position`; creación/reemplazo/borrado transaccionales, sin acceso externo a la transacción durante el callback. Si reemplazar puntos obliga a reinserción, conservar sus IDs para los puntos retenidos. No guardar distancias como fuente de verdad ni duplicar assets en DB. Pruebas con archivo temporal, cierre y reapertura, FK/cascade y fallo inyectado. Android oficial; no prometer SQLite en Linux sobre la base del contador.

## Disposición objetivo

```text
mars_explorer/
  AGENTS.md, README.md, LICENSE, THIRD_PARTY_NOTICES.md, .env.example
  pubspec.yaml, pubspec.lock, analysis_options.yaml, opencode.jsonc
  .opencode/{agents/,skills/mars-data-testing/SKILL.md}
  .github/workflows/ci.yml
  spec/{spec,scenarios,plan,tasks}.md
  docs/{propuesta,arquitectura,roadmap,progress,traceability,bitacora_ia}.md
  docs/{api,seguridad,mcp,investigacion,retrospectiva,data_provenance,agent_evaluation,toolchain}.md
  docs/adr/
  assets/{manifest.json,data/{perseverance,curiosity}/,maps/,images/perseverance/}
  lib/
    main.dart
    domain/
      entities/{rover,mars_region,geo_coordinate,rover_waypoint,rover_traverse,expedition,expedition_point,mission_budget}.dart
      repositories/{rover_repository,expedition_repository,photo_repository}.dart
      usecases/{load_rover_region,calculate_route_distance,validate_expedition,create_expedition,list_expeditions,update_expedition,delete_expedition}.dart
      services/geometry/
      errors/
    data/
      models/{rover_waypoint_model,rover_traverse_model,expedition_model}.dart
      parsers/geojson_parser.dart
      datasources/{rover_asset_datasource,expedition_sqlite_datasource,photo_asset_datasource}.dart
      repositories/{rover_repository_impl,expedition_repository_impl}.dart
      database/app_database.dart
    presentation/
      app.dart
      pages/{explorer_page,expedition_editor_page,expeditions_page,gallery_page}.dart
      viewmodels/{explorer_viewmodel,expedition_editor_viewmodel,expeditions_viewmodel}.dart
      widgets/, state/, theme/
  test/{domain/,data/,presentation/,fixtures/}
  integration_test/, scripts/, evidencias/
  android/, ios/, linux/, macos/, web/, windows/ (scaffold existente)
```

Ubicaciones de referencia, no instrucción para generar archivos vacíos. La galería/fotos/presupuesto/mapa base son condicionales; el inventario P1 no propone nuevas dependencias aún. `references/` es material local, no asset de la app.

## Decisiones y correspondencia académica

| ADR propuesto | Razón y criterio de revisión | Fuente |
|---|---|---|
| A01 Monolito offline, capas y MVVM solo en presentación | Independencia del dominio, responsabilidades cohesionadas; ViewModels sustituyen dependencias por fakes. Conceptos POO: encapsular estados, polimorfismo por puertos, composición y herencia solo natural. SOLID: un motivo de cambio, extensión por adaptadores, sustitución verificada, interfaces pequeñas y dependencias invertidas. | `Semana5_Arquitectura_POO_SOLID.pptx`, diap. 8–15, 18–22 (estructura en 21). |
| A02 Provider/ChangeNotifier + constructor | Publish–Subscribe y separación estado efímero/app; no Riverpod, Drift ni estado global. | `Semana6_Estado_Persistencia_TiempoReal.pptx`, diap. 5, 7–15, 33–34. |
| A03 SQLite/sqflite y ciclo de vida único | Persistencia local real y testable; atomicidad y asincronía; no imitar tiempo real con nube. | Semana 6, diap. 18–26; `Semana4_ClienteServidor_REST.pdf` (asincronía/JSON). |
| A04 Assets verificados + cartografía de Marte | Reproducción offline y diferencia histórica/modelada; la proyección/medición requieren verificación independiente. | AGENTS §§5–7, guía NASA pp. 23–24. |
| A05 SDD → BDD → TDD → revisión | Spec primero; prueba independiente roja/verde si corresponde; revisión humana bajo CI. | Semana 7, diap. 8–18, 23–31; Semana 8, diap. 4–12, 15–22; `Proyecto_Final.pdf`, pp. 2–7. |

## Implementación real M05/M06 (Claude Code, segundo colaborador, 6 dic. 2026)

Estructura por capas sin cambios de forma; todo nuevo archivo vive en `domain/`, `data/` o `presentation/` y el [check de arquitectura](../scripts/architecture_check.dart) pasa 12/12. Esquema, contratos y semántica transaccional en [api.md](api.md).

| Capa | Archivos nuevos o tocados | Decisión |
|---|---|---|
| domain | `entities/{expedition,planning_region}.dart`, `errors/expedition_failure.dart`, `repositories/expedition_repository.dart`, `usecases/{calculate_route_distance,validate_expedition,save_expedition,list_expeditions,get_expedition,delete_expedition}.dart` | Reutiliza `marsDistanceKm` y `marsMeanRadiusKm` sin editar `mars_geometry.dart`. `SaveExpedition` reúne crear/actualizar (comparten validación, recorte y reloj UTC). Problemas de validación tipados; el texto en español se decide en presentación. |
| data | `database/app_database.dart`, `models/expedition_model.dart`, `datasources/expedition_sqlite_datasource.dart`, `repositories/expedition_repository_impl.dart` | `sqflite` + `path` ya fijados en M01; ninguna dependencia nueva. |
| presentation | `viewmodels/{expedition_editor,expeditions}_viewmodel.dart`, `pages/{expedition_editor_page,expeditions_page,home_shell,expedition_navigation}.dart`, `state/expedition_messages.dart`, `mars_explorer_app.dart`; cambios **aditivos** en `widgets/rover_map.dart` y `theme/explorer_theme.dart` | Editor con ViewModel por ruta (borrador inmutable, pila de deshacer acotada a 100 pasos, distancias derivadas), lista app-scoped que se refresca tras cada escritura confirmada. `RoverMap` recibe parámetros opcionales (`plannedRoute`, `planningMode`, `onPlanningTap`); sin ellos el Explorador se comporta igual. Ruta hipotética en lavanda, discontinua y numerada (no solo color). |
| raíz | `main.dart` | Un `AppDatabase`, repositorios y casos de uso inyectados por constructor; `MultiProvider` registra casos de uso y ViewModels. `ExplorerApp` del primer colaborador se conserva para sus pruebas; la app completa arranca con `MarsExplorerApp` (`NavigationBar` Explorar / Expediciones). |

Gestos (AC04): el toque se reconoce en un `GestureDetector.onTapUp` fuera del `InteractiveViewer`; la arena de gestos asigna arrastre y pellizco al visor, así que no añaden puntos (prueba de widget con arrastre y pellizco de dos dedos). En modo plan, un toque sobre un punto de paso histórico (radio de 24 px existente) toma su coordenada exacta y guarda su ID, pero el punto sigue siendo hipotético. Alternativa accesible sin mapa: diálogo de coordenadas en grados decimales.

Decisiones de revisión registradas: se rechazó volver privado el constructor de `PlanningRegion` (los fixtures sintéticos lo usan y el flujo de guardado solo construye regiones con `fromSnapshot`; los `CHECK` de SQLite acotan rangos canónicos). Pendiente de coordinación con el primer colaborador: el checker no restringe paquetes externos en presentación (p. ej. `sqflite`), por ser un archivo compartido de CI.
