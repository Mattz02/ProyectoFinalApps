# Propuesta — Mars Explorer: atlas y planificador de expediciones

**USFQ, Programación Asistida de Aplicaciones · presentación: martes 8 de diciembre de 2026 (America/Guayaquil).** Repositorio: [ProyectoFinalApps](https://github.com/Mattz02/ProyectoFinalApps). Equipo/modalidad y acceso del profesor: por confirmar con el supervisor. Propuesta M00 pendiente de aprobación.

Los mapas, recorridos y observaciones de los rovers se publican en formatos técnicos dispersos. Mars Explorer los convierte en una experiencia didáctica para estudiantes, docentes y aficionados: seguir a Perseverance en Jezero y a Curiosity en Gale–Mount Sharp, inspeccionar observaciones con fuente, diseñar un recorrido hipotético, entender su distancia modelada y guardarlo para retomarlo sin internet.

El producto mínimo es una app Android gratuita, en español y sin cuentas: selección de región, mapa navegable, detalle de waypoints, edición ordenada con deshacer, CRUD transaccional y créditos científicos. La interfaz distinguirá recorridos históricos de expediciones simuladas por estilo, etiquetas y color. Si P0 pasa, la primera mejora es comparar expediciones con los mismos supuestos de tiempo; después se prioriza una mejora visual defendible con datos reales. El mapa esquemático con retícula es preferible a una imagen sin georreferenciación válida.

Se conserva el scaffold Flutter. Se propone Material 3, arquitectura limpia por capas, MVVM/Provider y SQLite local. La investigación verificará convenciones de coordenadas de Marte, proyección local e Haversine con referencias analíticas y puntos verificados. No es un producto NASA, un sistema de navegación ni una evaluación de terreno o seguridad. Las observaciones tienen fecha de corte; la distancia simulada no es odometría.

Entrega prevista: APK reproducible y probado offline, documentación y evidencia de SDD → BDD → TDD, CI por PR, uso real de MCP, al menos un bloque avanzado evaluado, investigación aplicada, presentación, respaldo grabado y defensa. No se promete ninguna función opcional no verificada. Véanse la [especificación](../spec/spec.md), la [arquitectura](arquitectura.md) y los [gates](roadmap.md).
