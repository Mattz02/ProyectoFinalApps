# Roadmap — 6 al 8 de diciembre (America/Guayaquil)

La fecha final no se mueve. Los bloques son orden de trabajo, no garantías de
entrega. M00–M06 figuran como baseline integrado en `2d626df`; M07 agrega
F10 y deja las demás P1/P2 fuera de alcance. M08 terminó con el experimento
de orquestación evaluado a ciegas: 30/30 en ambos brazos y 51 s frente a
388 s; la hipótesis de mejora no se respaldó. M09 conserva el APK P0 y el
candidato M07 local, pendientes de revisión, CI y publicación autorizadas.
Ver [tareas](../spec/tasks.md) y [estado verificable](progress.md).

| Día / orden | Hito | Gate de salida |
|---|---|---|
| Domingo 6 · primero | M00: aprobar spec, BDD, arquitectura, alcance y ownership | Sin implementación de producto antes del visto bueno humano |
| Domingo · después | M01: baseline reproducible, revisar lockfile/SDK, CI y permisos; trasladar evidencia anterior de MCP sin inventar ejecución nueva | Primer PR con CI iniciado y resultados reales; tests base/análisis/build atribuibles y versiones documentadas |
| Domingo · camino crítico | M02: fuentes de ambos rovers, licencia/CRS y hashes, parser TDD; iniciar experimento acotado | Cuatro archivos verificables y smoke tests del dataset, o bloqueo explícito sin datos falsos |
| Domingo · núcleo | M03–M04: geometría, mapas y exploración de dos regiones, mapa/lista y detalle | AC01–04 y partes relevantes de AC11/21, con retícula válida si falla mapa base; intento inicial de ráster ≤60 min, solo si no amenaza P0 |
| Lunes 7 · primero | M05–M06: editor y CRUD SQLite | AC05–12; flujo de APK fuera de línea con reinicio y rollback; sin P1 si no pasa |
| Lunes · después | M07–M08: accesibilidad, presupuesto/comparación, mejora visual viable, investigación, pruebas, seguridad, QA y evidencia avanzada | P0 verde; solo P1 con criterios verificados; experimento o skill evaluado; CI y permisos revisados |
| Lunes noche | M09: congelar, preparar candidato, docs y grabación de respaldo si está instalado | APK candidato, checksum, lista de P1 omitidas, evidencia de investigación y revisión humana pendiente |
| Martes 8 | Verificación final, demo, grabación verificada, presentación y defensa | Smoke Android offline; reproducibilidad desde checkout limpio; solo arreglos bloqueantes. Tag/publicación únicamente con aprobación y derechos aclarados. |

Si el domingo no se verifican los datos, pedir snapshot autorizado o alternativa oficial y suspender mejoras; un fixture no satisface P0. Si el lunes falta editor, persistencia, CI o evidencia académica, recortar las mejoras opcionales antes de sacrificar verificación. Si el release no cumple, presentar el estado real y los límites; no promover el candidato por calendario.
