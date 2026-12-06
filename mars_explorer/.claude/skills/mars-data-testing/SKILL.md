---
name: mars-data-testing
description: Verify Mars rover GeoJSON, coordinate conventions, map math, route distance and planetary data regression tests.
---
# Planetary data QA
Use AGENTS.md sections 5–7, 9 and 12 and the actual approved fixtures. Inspect source schema, provenance, geometry types, coordinate order, units and spatial reference before deriving tests. Never assume Earth WGS84 or infer a missing convention. Derive independent expected values using spherical geometry: zero, symmetry, equatorial 1-degree arc, antimeridian, near poles and antipodes; check tolerances and clamping. Include invalid ranges, NaN/infinity, empty routes, missing optional metadata and malformed geometry. Confirm separation of observed versus hypothetical routes. Test coordinate transform round-trips if implemented and avoid presenting schematic backgrounds as georeferenced imagery. Write failing tests before fixes, then run focused and regression tests with approval. Return actual command, exit code, findings and limitations; record whether the skill was invoked and compare against a controlled baseline. Do not fabricate data or results.
