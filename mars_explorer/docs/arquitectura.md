# Arquitectura propuesta — M00

Pendiente de aprobación. Hoy `lib/main.dart` contiene el contador y su UI; `test/widget_test.dart` comprueba 0→1. No se ha migrado ni recreado el scaffold. Conservarlo y ejecutar su regresión antes/después del primer cambio aprobado; no añadir un ViewModel al contador para simular progreso.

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
