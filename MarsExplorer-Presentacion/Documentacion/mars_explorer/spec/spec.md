# Especificación de producto — Mars Explorer

**M00 · propuesta para aprobación.** [AGENTS.md v1.2.0](../AGENTS.md) es la constitución. Este archivo es la única especificación de producto derivada; [scenarios.md](scenarios.md) define sus pruebas de aceptación.

## Requisitos funcionales

| ID | Prioridad | Comportamiento verificable | Aceptación |
|---|---|---|---|
| F01 | P0 | Explorar Perseverance/Jezero y Curiosity/Gale–Mount Sharp con instantáneas reales de recorridos y puntos, sin mezclar regiones. | AC01–02, AC11–12 |
| F02 | P0 | Mapa con pan, pellizco/rueda según plataforma, ajustar/restablecer, norte, referencia, leyenda, recorridos y puntos seleccionables. | AC01–04, AC21 |
| F03 | P0 | Detalle desde mapa o lista: rover, coordenadas, fuente, sol y elevación/distancia reportadas solo si existen y sus unidades están verificadas. | AC03 |
| F04 | P0 | Expedición nombrada de una región: añadir, quitar, reordenar, deshacer última edición, ver orden y distancias por tramo/total; confirmar descarte de cambios. | AC04–07, AC21 |
| F05 | P0 | Crear, listar, abrir, editar y borrar con confirmación; conservar ID, orden y datos tras reiniciar; escritura atómica. | AC07–12 |
| F06 | P0 | Mostrar crédito, fecha de instantánea, referencia y modelo/limitaciones; separar observación histórica de estimación, sin atribuir respaldo NASA/JPL. | AC01, AC03–05, AC11 |
| F07 | P0 | Material 3, español, estados explícitos de carga, vacío, error recuperable y éxito; flujo accesible y offline. | AC11–12, AC21 |
| F08 | P1 | Mapa base real alineado y reutilizable, con fallback esquemático etiquetado. | AC13 |
| F09 | P1 | Filtrar por sol y reproducir si la cronología es verificable; si no, limitar la animación a puntos con sol y mantener el recorrido íntegro. | AC14 |
| F10 | P1 | Presupuesto simulado y comparación de dos expediciones de la misma región con idénticos supuestos. Primero tras P0. | AC15–16 |
| F11 | P1 | Galería offline Perseverance con archivos y metadatos cotejados; filtrar por sol/cámara. Compartir sol no implica posición. | AC17 |
| F12 | P1 | Gráfico histórico con elevaciones reportadas, huecos visibles y selección ligada al mapa. | AC18 |
| F13 | P1 | Exportar reporte determinista (para la misma entrada y fecha de referencia), con supuestos, puntos ordenados, modelo y procedencia. | AC19 |
| F14 | P2 | Asistencia restringida a un grafo histórico verificado; distinguir distancia directa y resultado sobre el grafo. | §9 y §7.5 de AGENTS; derivar BDD antes de activarla |
| F15 | P2 | Pendiente/relieve de DEM validado; sin inferencia de riesgo. | Derivar BDD de CRS, resolución y nodata antes de activarla |
| F16 | P2 | Localización inglesa y mejoras opcionales de accesibilidad/UX, favoritos o escritorio según tiempo. | Derivar BDD por capacidad antes de activarla |

No hay función P0 implementada en el scaffold. P1/P2 están **no implementadas**, no comprometidas para lanzamiento. No se corta P0, investigación, CI, MCP, pruebas ni el bloque avanzado. Se recorta primero P2, luego exportación, gráfico, galería y adornos. Presupuesto F10 y una mejora visual verificable tienen prioridad. Sin backend, cuentas, terreno 3D, servicios de pago, refresco de red obligatorio o cartografía terrestre.

## Reglas y requisitos no funcionales

| ID | Requisito y criterio de comprobación |
|---|---|
| NFR01 Offline | APK instalado con red deshabilitada desde el arranque: Explorar y CRUD completo tras reiniciar sin login ni descargas en ejecución (AC01, AC12). Datos empaquetados, restauración por SQLite; acciones del sistema opcionales no bloquean P0. |
| NFR02 Ciencia | M02 valida cada rover antes de documentar claves, unidades, orden de ejes, signo de longitud y tipo de latitud. Normalizar oeste/este solo con evidencia a longitud este `[-180,180)`, latitud `[-90,90]`, valores finitos, preservar IDs y segmentos disjuntos. No WGS84, no datos inventados; ausencia ≠ cero. Modelo esférico con radio de proyecto `3389.5 km` (cita precisa pendiente), Haversine, delta mínimo de longitud, clamp numérico y redondeo solo al mostrar. Proyección local equirectangular con escala uniforme e inversa; fondo de retícula si no se valida el ráster. Comparar medición y modelo únicamente con unidades y limitaciones verificadas. |
| NFR03 Recuperación e integridad | Fallos tipados de fuente ausente/inválida e I/O; error accionable con reintento apropiado, sin datos falsos ni éxito engañoso. Validar nombre recortado 1–80 caracteres, 2–200 puntos, coordenadas finitas y dentro de la extensión validada, región soportada y supuestos finitos. No persistir estado parcial. UTC interno, escritura atómica, FK y orden explícito (AC07–11). |
| NFR04 Accesibilidad y UX | Probar flujo en 360×640 dp y un viewport mayor (p. ej. 412×915 dp), escala de texto 1× y 2×, teclado y áreas seguras; sin overflow ni pérdida de acciones de P0. Etiquetas semánticas, acciones con objetivos de aprox. 48 dp, selección anunciable, estilos/etiquetas además de color y lista alternativa para selección/edición; no fingir habilitación de acciones no disponibles (AC21). |
| NFR05 Seguridad | Sin secretos, recolección de datos personales ni permisos sensibles de Android sin aprobar. Validar entrada; SQL parametrizado y transacciones; para ingestión acotar tamaño/conteo antes de parsear, usar HTTPS y hosts aprobados, verificar hashes y tratar bytes como datos. Cotas concretas de snapshot y política de geometrías inválidas se congelan en M02 con evidencia; documento/CRS inválido no se presenta como válido. Exportación, si se activa, con selector/control de ruta, sin sobreescritura no confirmada. |
| NFR06 Rendimiento | Objetivo, no medición: primer mapa utilizable en ~3 s o menos. Medir 5 arranques fríos en el mismo Android identificado con build profile/release, sin red, reportar mediana y rango hasta mapa interactivo; registrar frame timings en un recorrido fijo de pan/zoom y edición con 2, 20 y 200 puntos. No realizar I/O en build/paint; investigar cualquier jank reproducible antes de optimizar. |
| NFR07 Reproducibilidad | Checkout limpio con versiones fijadas, lockfile rastreado, fixtures etiquetados, pruebas normales sin red, validación de capas e imports/exports, formato, análisis, cobertura y APK por PR (AC20); objetivo aspiracional ≥80% de líneas del dominio escrito a mano. |

F10, si se activa: propuesta de límites del formulario `0 < speedKmH ≤ 100`, `0 < maxTravelHours ≤ 1000`, `0 ≤ reserva < 100%`; parseo finito y sin divisiones por cero. `movingHours = distanceKm / speedKmH`; `usableHours = maxTravelHours × (1 − reserva)`; restante = utilizable − movimiento. Igualdad se considera dentro del **modelo**; no es una garantía de seguridad, oxígeno, batería, clima ni aptitud de la ruta. No duplicar trayecto silenciosamente.

**Dependencia externa M02:** faltan cuatro archivos NASA/JPL (traverse y waypoints por rover), metadatos CRS (referencia espacial) y derechos verificables. Preferir una instantánea del curso autorizada, si existe, o las fuentes oficiales de AGENTS §5. No fijar esquemas fuente, coordenadas ni cobertura antes de inspeccionarlos.
