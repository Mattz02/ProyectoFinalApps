# Plan SDD

[AGENTS.md](../AGENTS.md) es la constitución; [spec.md](spec.md) es la única especificación y [scenarios.md](scenarios.md) su aceptación derivada. [Arquitectura](../docs/arquitectura.md) diseña la solución; [tasks.md](tasks.md) ordena el trabajo.

Se verificó CLI `specify 1.2.0`; `specify integration status` no reconoce este checkout como proyecto Spec Kit (no hay `.specify/`). No se inicializó ni instaló una integración sobre la app. En este hito se usan equivalentes versionados:

| Etapa de clase | Artefacto/acción aquí |
|---|---|
| constitution | AGENTS.md 1.2.0, sin copia ni cambios |
| specify / clarify | Requisitos, BDD y decisión humana M00 |
| plan / tasks | Arquitectura, este plan y tareas con dependencias/IDs |
| implement | Solo tras aprobación, contratos exactos y pruebas rojas independientes cuando proceda |
| converge | Revisar BDD, arquitectura, trazabilidad y evidencia real; no se presume que el comando exista en el CLI integrado |

Si más adelante se evalúa integración OpenCode, revisar comandos reales y ruta generada en un checkout aislado con aprobación. No publicar otro `specs/` con los mismos comportamientos.

## Evaluaciones avanzadas (diseño, no ejecución)

**Experimento 1: orquestación.** Tarea acotada M03: proyección local directa/inversa y error observado en el round-trip sintético de AC04. Congelar especificación, fixtures, rúbrica y base **posterior a aprobación**, antes de implementar. El humano escribe/custodia holdout independiente (delta de longitud, tolerancia, límites, eje e inputs inválidos). Abrir dos worktrees aislados desde esa base, sin compartir propuestas ni código: un Sol sin delegación vs Mission Control Sol con Planetary Data y QA independiente bajo contratos exactos. Misma entrada, herramientas y contexto permitido, mismo presupuesto total propuesto de 30 minutos por brazo, incluida coordinación; anotar modelo/variante y diferencia de QA como confusor. Sin cambiar tests después de ver resultados; si hay error en el protocolo, documentar y repetir ambos. Capturar tiempo de pared y retrasos, pass/total de holdout, bordes válidos nuevos, defectos por severidad, intervenciones (aprobación/corrección humana registrada), tokens/costo si se exponen (N/D si no) y misma rúbrica ciega de claridad, dependencias y testabilidad. El humano elige si integra algún resultado.

**Experimento 2: skill.** En M02/M03, reservar una misma tarea de derivación de fixtures (p. ej. geometrías disjuntas y datos ausentes del parser), una base congelada y dos sesiones limpias del mismo agente/modelo, sin delegación y con mismo input, permiso y tiempo propuesto de 15 minutos por brazo. Diferencia única: cargar `mars-data-testing` en un brazo y no en el otro. Evaluar a ciegas detección de errores, oráculos independientes/CRS/unidades, casos válidos nuevos y falsos positivos con la misma rúbrica previa y fixtures etiquetados. Registrar traza de carga/no carga, orden, confusores, versión y datos redaccionados. No mezclar con el experimento 1 ni presentar un resultado nulo como superioridad.

Antes de cada ensayo el humano aprueba presupuesto, base y holdout. Iniciar antes de M08; si la comparación multiagente no es reproducible, priorizar la evaluación de la skill y reportar la orquestación como intentada. Ambos planes necesitan aprobación y no sustituyen uso real de MCP. Guardar `docs/agent_evaluation.md` y evidencia sanitizada en `evidencias/`, más `docs/mcp.md` (OpenCode → cliente MCP → Dart por stdio; raíces, operación, salida y permisos). No enviar referencias restringidas ni transcripciones a proveedores no autorizados.
