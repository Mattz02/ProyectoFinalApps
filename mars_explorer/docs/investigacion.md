# Investigación aplicada — cartografía planetaria y evaluación de orquestación de agentes

## Segunda técnica investigada: comparación controlada de flujos de agentes

Además de la geometría planetaria, el proyecto investigó una práctica de
ingeniería de software asistida por IA: **cómo medir, en lugar de suponer,
si un flujo orquestado con especialistas supera a un agente único**. La
técnica aplicada es un experimento pareado con holdout independiente y
evaluación a ciegas; el protocolo, los intentos y los datos completos están
en [agent_evaluation.md](agent_evaluation.md).

- **Qué se aplicó:** una tarea de dominio pura y acotada (generar un
  reporte de expedición determinista en memoria, AC19/F13) se entregó a
  dos brazos desde la misma base `2d626df` y el mismo paquete público
  con hash. El brazo A usó un solo modelo; el B, un orquestador con dos
  especialistas de solo lectura. Las entregas se sellaron con
  identificadores aleatorios y el supervisor las puntuó con 30 casos
  privados antes de abrir el mapa de identidades.
- **Resultados reales (evaluación del supervisor, 8 dic. 2026):**

  | Métrica | A: un agente | B: orquestado |
  |---|---|---|
  | Holdout privado (primera ejecución y repetición) | 30/30 y 30/30 | 30/30 y 30/30 |
  | Arquitectura / mantenibilidad (rúbrica cegada) | 4/4 y 4/4 | 4/4 y 4/4 |
  | Defectos reproducibles | 0 | 0 |
  | Tiempo de pared | **51 s** | **388 s** |

- **Qué funcionó:** el holdout independiente y la evaluación a ciegas
  evitaron que la preferencia por un flujo influyera en la puntuación.
  Los canarios de permisos con fixtures sintéticos detectaron dos fallos
  de infraestructura antes de la corrida válida.
- **Qué no funcionó y qué haría distinto:** la hipótesis de mayor
  corrección con orquestación **no se sostuvo** en esta tarea. Con un
  techo del 100 %, el holdout no distingue calidad por encima del
  umbral; una tarea más difícil o un holdout más exigente habrían dado
  más información. Una sola corrida válida y combinaciones de modelos
  distintas impiden atribuir la diferencia de tiempo solo a la
  orquestación.
- **Verificación:** [pruebas y hashes del sellado](agent_evaluation.md);
  ningún caso del holdout se ejecutó en la máquina experimental.
- **Errores del agente corregidos durante el experimento:** dos
  configuraciones de permisos erróneas del lanzador (listar `/task` y
  leer `SHA256SUMS`) que detuvieron dos intentos, y una edición del
  script en plena ejecución del canario. Registro en la
  [bitácora](bitacora_ia.md).

## Geometría planetaria y mapa del Explorador — M03

## Extensión aplicada M07: presupuesto y comparación

- Un solo recorrido Haversine alimenta la distancia de cada ruta. El
  simulador divide su total no redondeado por la velocidad, aplica la
  fracción de reserva a las horas disponibles y resta la duración. No
  añade vuelta ni usa una elevación histórica para el trazado hipotético.
  La comparación usa los mismos supuestos y calcula B menos A antes de
  formatear. La tolerancia de `4 × ε × max(horas)` neutraliza ruido
  de punto flotante a la escala de las cantidades, no se basa en el
  redondeo de pantalla. No es una incertidumbre del modelo físico.
- Oráculos analíticos: 30 km a 4 km/h = 7,5 h; 10 h con 25 % de reserva
  dan 7,5 h utilizables. Un arco adicional de 1° da
  `3389,5 × π / 180` km (≈59,157935), y a 2 km/h un delta de
  ≈29,578967 h. Son fixtures sintéticos usados en pruebas, no viajes reales.
- [Factibilidad F08](../evidencias/M07-factibilidad-mapa-base.md): se
  conserva la retícula porque no se midió el error residual ni se
  verificó la redistribución de un producto georreferenciado. El test
  AC04 usa dos objetivos sintéticos y un ajuste geométrico independiente
  tras rueda, arrastre y redimensión (`1e−6°` para el punto libre;
  coordenada idéntica de fuente para el waypoint ajustado). Esto no
  valida alineación de ráster.

El radio **medio volumétrico** de 3 389.5 km viene de la [Mars Fact Sheet, NSSDCA/NASA](https://nssdc.gsfc.nasa.gov/planetary/factsheet/marsfact.html), fila *Volumetric mean radius*. No se confunde con el radio ecuatorial de 3 396.2 km ni con el parámetro 3 396 190 m del visor MMGIS. [Procedencia](data_provenance.md) documenta por qué las coordenadas no son WGS84 terrestre.

El dominio aplica Haversine con diferencia mínima de longitud, clamp y formulación estable cerca del antipodal. La proyección equirectangular local aplica `x = R cos(φ₀) Δλ`, `y = R Δφ` en km. Presentación convierte a píxeles con escala uniforme y eje Y invertido; la inversa de `InteractiveViewer` recupera la ubicación tras pan/zoom. El radio de selección es en píxeles de pantalla, independiente del zoom. Se conservan las discontinuidades; la escala y la retícula son del modelo, no del terreno.

| Cotejo independiente | Referencia |
|---|---|
| 1° de arco ecuatorial | `Rπ/180 = 59.1579349963 km` |
| Un cuarto de circunferencia | `Rπ/2 = 5324.2141496713 km` |
| 179.9° E → 179.9° W en el ecuador | `0.2 × Rπ/180 = 11.8315869993 km` |
| Inversa geográfica y de viewport | pruebas sintéticas con tolerancia angular `1e-6°`, incluidas dos dimensiones de viewport y transformación no trivial |

Para reproducir el cotejo de los pares extremos del archivo de waypoints: tomar la primera y última posición, calcular Haversine con el radio documentado y comparar con `hypot(R cos(φ₀) Δλ, R Δφ)`, usando como `φ₀` el punto medio del rango de latitud de waypoints del archivo. Cálculo independiente en Python:

| Rover | Haversine (km) | Plano (km) | Plano − esfera |
|---|---:|---:|---:|
| Perseverance | 12.227021 | 12.225621 | −1.399 m |
| Curiosity | 14.433159 | 14.433160 | +0.000663 m |

Son pares ilustrativos entre puntos; la cercanía numérica no verifica distancias de conducción, la exactitud de un datum ni la traversabilidad. Sin DEM ni validación elipsoidal, no se estima pendiente, riesgo o ruta óptima. Las pruebas analíticas independientes están en `test/domain/mars_geometry_test.dart`; el round-trip de viewport y las gestualidades están en `test/presentation/rover_explorer_test.dart`.

**Mapa base:** los configs [Jezero](https://mars.nasa.gov/maps/location/api/configure/get?mission=M20) y [Gale](https://mars.nasa.gov/maps/location/api/configure/get?mission=MSL) referencian mosaicos ortorrectificados HiRISE/CTX por teselas. La plantilla de teselas no acredita por sí sola la transformación raster→viewport, alineación con puntos de control ni derechos de redistribución de cada mosaico. Se eligió una **retícula esquemática** sin imágenes ni dependencia de red. F08 no se implementó.

## M05/M06 — distancias de expedición y región de planificación

- **Reutilización:** cada tramo usa el `marsDistanceKm` existente (Haversine, R = 3 389.5 km); el total es la suma de tramos con precisión doble y se redondea solo al mostrar (m < 1 km, km con 2 decimales). No se duplicó geometría.
- **Pruebas independientes:** oráculos analíticos sin llamar a la implementación (arco ecuatorial de 1° = `Rπ/180` = 59.1579349963 km, arcos de meridiano, antimeridiano 179.9°E→179.9°W = 0.2·`Rπ/180`), con tolerancia relativa `1e-9`. Invertir una ruta conserva el total (AC06).
- **Región de planificación:** el proyecto amplía la caja angular de los vértices y waypoints de cada instantánea verificada. Usa un parámetro de 2 km: en latitud convierte un arco de meridiano a grados y, en longitud, un arco sobre el paralelo de mayor latitud absoluta de la caja ya ampliada en latitud. Es un margen rectangular angular, no una distancia mínima de gran círculo desde los datos, un límite de NASA, ni una garantía de seguridad o transitabilidad. Los límites reproducidos con los GeoJSON originales (ejes `[lon, lat]` contrastados con sus propiedades) son Jezero lat 18.38616–18.53347, lon 77.18113–77.49879 E y Gale lat −4.86142 a −4.55533, lon 137.31878–137.48341 E. Coincidencia ≤ `1e-9°` (`test/data/planning_region_snapshot_test.dart`). Cambiar la instantánea puede afectar la validación cerca del borde.
- **Verificación en dispositivo:** en Gale, la app mostró tramos 3.44 / 4.89 / 3.72 km y total 12.05 km; Haversine en Python sobre las coordenadas guardadas en SQLite dio 3.437 / 4.892 / 3.719 y 12.048 km (también 11.504 y 14.364 km tras quitar y reordenar). [Evidencia](../evidencias/M05-M06-android-offline.md).
- **Límites:** distancia de gran círculo entre puntos hipotéticos; no es odometría, no considera relieve, pendiente ni obstáculos, y no garantiza transitabilidad. Ajustar un toque a un punto de paso histórico copia su coordenada, pero el punto sigue siendo hipotético y no hereda elevación.
