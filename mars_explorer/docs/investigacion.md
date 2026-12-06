# Geometría planetaria y mapa del Explorador — M03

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
