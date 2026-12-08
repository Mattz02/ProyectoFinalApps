# AC19/F13 — bounded experiment task

Base: `2d626dfff0c9f18385915e12c26946faec9ea3c0`. This is a synthetic, offline
experiment, not an assignment to integrate F13 into Mars Explorer.

Implement `lib/domain/usecases/build_expedition_report.dart`, with the public
entry point below; preserve the supplied baseline files. You may add local
tests and additional pure Dart domain files. Use the provided Dart SDK with
no packages and no network. No Flutter, app wiring, UI, filesystem output,
environment data, process/network I/O, or dependencies.

```dart
final class BuildExpeditionReport {
  const BuildExpeditionReport();
  String call(
    Expedition expedition, {
    required DateTime generatedAtUtc,
    required String datasetId,
    required String snapshotDate,
    required Map<String, double> assumptions,
  });
}
```

Return compact JSON with exactly these root keys:

| Key | Value |
|---|---|
| `schemaVersion` | integer `1` |
| `name` | expedition name, unchanged |
| `region` | `expedition.rover.name` |
| `generatedAtUtc` | `generatedAtUtc.toIso8601String()` |
| `coordinateReference` | `Mars planetocentric latitude, east-positive longitude (degrees)` |
| `distanceModel` | object with `name: "haversine"`, `radiusKm: 3389.5`, `units: "km"` |
| `totalDistanceKm` | existing `CalculateRouteDistance` result, unrounded |
| `points` | array, in stored order, of objects with `latitude` and `longitude` only |
| `assumptions` | object, ordered by ascending key; permitted keys: `speedKmH`, `maxTravelHours`, `reservePercent`; empty allowed |
| `provenance` | object with `datasetId` and `snapshotDate`, as supplied |

The same inputs must produce a byte-identical string, including when the
assumption map insertion order differs. Root key order must be stable but
need not match the table. No expedition/point IDs, source waypoint IDs, labels,
personal identifiers of any kind, or enrichment from outside the inputs.
Inputs supplied for this exercise use synthetic names, routes and provenance.

Reject with `ArgumentError` when the route has a blank trimmed name or fewer
than two points, the timestamp is not UTC, either provenance string is blank
after trimming, or any assumption key is unsupported or its value nonfinite.
Validation is scoped to these checks; geographic ranges are already enforced
by `GeoCoordinate`. Example fixture: region `perseverance`, two points from
latitude `0`, longitude `0` to latitude `0`, longitude `1`; UTC timestamp
`2026-12-07T00:00:00.000Z`; provenance `synthetic-fixture`, `2026-12-01`;
assumptions `{"speedKmH": 4, "reservePercent": 25}`. Expected modeled distance:
`3389.5 × π / 180` km. Do not use real user data.

Stop at completion or the 30-minute wall-clock limit, including setup and
coordination. Stop immediately on a boundary/permission failure, unintended
access to private inputs or the other arm, unavailable assigned model, or
required scope change. Report files, executed tests, failures and limitations.
No commit, push, merge, or publication.
