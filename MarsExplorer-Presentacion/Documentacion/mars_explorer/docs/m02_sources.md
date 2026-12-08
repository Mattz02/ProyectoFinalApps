# Candidatos de datos para M02 — investigación de solo lectura

**Registro histórico de M01.** El inventario vigente de los cuatro originales confirmados y validados está en [procedencia de M02](data_provenance.md). No se adoptó la alternativa PDS.

6 dic. 2026 · M01-SOURCES. No se guardaron archivos de datos, no se creó manifiesto ni parser y no se asignaron propiedades de producción. Las respuestas de `webfetch` reportadas por Planetary Data expusieron cuerpos, no el código HTTP numérico.

| Fuente | Disponibilidad observada y límites |
|---|---|
| [Perseverance traverse](https://mars.nasa.gov/mmgis-maps/M20/Layers/json/M20_traverse.json) | Se obtuvo una colección con `LineString` en la vista preliminar. Declara `CRS84`: una etiqueta terrestre no establece el datum de Marte. |
| [Perseverance waypoints](https://mars.nasa.gov/mmgis-maps/M20/Layers/json/M20_waypoints.json) | Se obtuvo una colección con `Point` en la vista preliminar; sin CRS en la cabecera visible. Una coincidencia punto/recorrido respalda lon/lat localmente, no verifica tipo de latitud, datum vertical ni unidades de todos los campos. |
| Curiosity traverse y waypoints | Respondieron el [mapa oficial](https://science.nasa.gov/mission/msl-curiosity/location-map/) y el [visor MMGIS](https://mars.nasa.gov/maps/location/?mission=MSL&site=NOW). La UI no es el archivo: no se confirmaron URLs directas para ninguno de los dos GeoJSON. |
| Alternativa Curiosity (requiere aprobación) | [JPL PDS](https://planetarydata.jpl.nasa.gov/img/data/msl/msl_places/data_localizations/) lista `localized_pos.csv` y `localized_interp.csv`; se observaron filas del primero y etiquetas XML de ambos, no el cuerpo del segundo. El [SIS de PLACES](https://planetarydata.jpl.nasa.gov/img/data/msl/msl_places/document/PLACES_PDS_SIS.pdf) describe longitud este y separa latitudes planetocéntricas/de otra convención. Son tablas de localización, no capas MMGIS; los vértices interpolados no son observaciones individuales. |

La [ficha Mars Fact Sheet](https://nssdc.gsfc.nasa.gov/planetary/factsheet/marsfact.html) reportada por Planetary Data es referencia para **3389.5 km** de radio medio volumétrico, no un CRS. Antes de integrar: encontrar snapshot autorizado u originales de Curiosity, conservar bytes y SHA-256, inspeccionar geometrías, convenciones y puntos de control para cada rover y confirmar términos de redistribución. Las políticas generales de [NASA](https://www.nasa.gov/nasa-brand-center/images-and-media/) y [JPL](https://www.jpl.nasa.gov/jpl-image-use-policy/) no acreditan por sí solas la licencia de cada JSON. No escalar un fixture a dato del producto.
