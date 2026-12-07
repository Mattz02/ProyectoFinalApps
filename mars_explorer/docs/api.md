# API local, contratos y esquema SQLite — M05/M06

No hay servidor REST propio ni red en ejecución: la "API" de la app son los puertos del dominio y sus adaptadores locales. Los datos NASA siguen descritos en [procedencia](data_provenance.md); este documento cubre las expediciones del usuario (F04/F05).

## Puertos y casos de uso (dominio, Dart puro)

| Contrato | Archivo | Comportamiento |
|---|---|---|
| `ExpeditionRepository` | `lib/domain/repositories/expedition_repository.dart` | `list()` (más reciente primero), `findById(id)`, `create(draft, nowUtc)`, `update(draft, nowUtc)`, `delete(id)`. Lanza solo `ExpeditionFailure` (`validation`, `notFound`, `storage`), nunca excepciones de SQLite. |
| `CalculateRouteDistance` | `lib/domain/usecases/calculate_route_distance.dart` | Tramo `i` = Haversine(`p[i]`, `p[i+1]`) con el `marsDistanceKm` existente (R = 3389.5 km); total = suma de tramos; <2 puntos → 0 tramos y 0 km. Precisión completa hasta la vista. |
| `ValidateExpedition` | `lib/domain/usecases/validate_expedition.dart` | Devuelve todos los `ExpeditionIssue`: nombre recortado 1–80 puntos de código sin caracteres de control; 2–200 puntos; cada punto dentro de la región; región del mismo rover; etiqueta opcional 1–80 sin controles. |
| `SaveExpedition` | `lib/domain/usecases/save_expedition.dart` | Valida antes de escribir (si falla, no llama al repositorio), recorta el nombre, toma la hora del reloj inyectado en UTC truncada a milisegundos y crea (`id == null`) o actualiza. Sustituye a los propuestos `create_expedition`/`update_expedition`: ambos compartían validación, normalización y reloj. |
| `ListExpeditions`, `GetExpedition`, `DeleteExpedition` | `lib/domain/usecases/` | Delegación directa. `GetExpedition` vuelve a leer el registro confirmado antes de abrir el editor (tras reiniciar o si otro flujo lo borró). |
| `PlanningRegion` / `GeoBounds` | `lib/domain/entities/planning_region.dart` | Extensión de planificación = caja de todos los vértices de recorrido y puntos de paso de la instantánea NASA verificada + **2 km** (decisión del proyecto, no un límite publicado por NASA ni una zona segura). Bordes inclusivos; soporta antimeridiano. |

## Esquema SQLite v1 (`lib/data/database/app_database.dart`)

```sql
CREATE TABLE expeditions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL CHECK (length(name) BETWEEN 1 AND 80 AND name = trim(name)),
  region_id TEXT NOT NULL CHECK (region_id IN ('perseverance', 'curiosity')),
  created_at_utc INTEGER NOT NULL,   -- epoch ms UTC
  updated_at_utc INTEGER NOT NULL,   -- epoch ms UTC
  CHECK (updated_at_utc >= created_at_utc)
);
CREATE TABLE expedition_points (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  expedition_id INTEGER NOT NULL REFERENCES expeditions(id) ON DELETE CASCADE,
  position INTEGER NOT NULL CHECK (position >= 0 AND position < 200),
  latitude REAL NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude REAL NOT NULL CHECK (longitude >= -180 AND longitude < 180),
  label TEXT CHECK (label IS NULL OR length(label) BETWEEN 1 AND 80),
  source_waypoint_id TEXT CHECK (source_waypoint_id IS NULL OR length(source_waypoint_id) BETWEEN 1 AND 64),
  UNIQUE (expedition_id, position)
);
```

- **Sin distancias almacenadas:** se derivan de las coordenadas ordenadas en cada lectura.
- **Ciclo de vida:** un único `AppDatabase` creado en `main.dart` (intención Singleton de Semana 6) con `Future` de apertura compartido; si abrir falla se olvida y el siguiente acceso reintenta. `onConfigure` ejecuta `PRAGMA foreign_keys = ON`; `onUpgrade` falla explícitamente hasta que exista una migración probada. Archivo `mars_explorer.db` en `getDatabasesPath()` (almacenamiento privado de la app en Android).
- **Escrituras atómicas** (`expedition_sqlite_datasource.dart`): cada operación es un `db.transaction` que usa solo `txn`. `insert` = cabecera + puntos con `position` 0..n−1. `update` = verifica existencia y misma región, guarda los IDs de puntos que ya pertenecen a la expedición, borra puntos, actualiza nombre y `updated_at_utc = max(ahora, created_at_utc)` (nunca retrocede aunque el reloj del dispositivo lo haga), reinserta conservando un ID solo si era de esa expedición y no se repite. `delete` borra la cabecera; los puntos caen por `ON DELETE CASCADE`.
- **AUTOINCREMENT** evita reutilizar IDs tras borrar: un editor o lista desactualizados no pueden apuntar a otra expedición (hallazgo de la revisión de arquitectura).
- **SQL parametrizado:** valores siempre por `whereArgs`/mapas de `insert`/`update`; nombres de tabla y columnas son constantes.
- **Lectura ordenada:** lista por `updated_at_utc DESC, id DESC`; puntos por `position ASC`.
- **Errores:** el repositorio traduce `DatabaseException`, filas corruptas (`FormatException`/`ArgumentError`, región desconocida) y fallos de apertura a `ExpeditionFailure.storage`; inexistencia a `notFound`; cambio de región a `validation/regionMismatch`. La UI muestra mensajes en español sin rutas ni texto de excepciones.
