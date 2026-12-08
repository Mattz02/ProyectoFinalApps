# Mars Explorer — auditoría de recuperación y entrega

Referencia: `references/course/Proyecto_Final.pdf`, pp. 2–7. Las evidencias históricas y la verificación de recuperación se distinguen; la tabla no es una calificación.

## Requisitos constatados en el enunciado

- **§§7 y 11:** el README debe explicar qué es el producto, cómo instalarlo y ejecutarlo, mostrar capturas e identificar al equipo. El archivo raíz anterior a este PR solo explicaba el producto en una línea. El [texto académico](README_ACADEMICO.md) cubre los cinco elementos; se debe aplicar al README raíz antes de aprobar el PR si el entorno no permite editarlo.
- **§§3–6 y §8:** flujo funcional sin costo, persistencia y asincronía, SDD/BDD, arquitectura con diagrama y decisiones, pruebas con cobertura, CI, uso real de MCP, bloque avanzado e investigación aplicada, seguridad y al menos tres errores de IA con correcciones. La matriz de abajo enlaza las evidencias; las pruebas están en `test/` e `integration_test/` y el workflow de GitHub Actions está en la raíz del repo. `mars_explorer/` agrupa código, guías, configuración y evidencias.
- **§§2, 7, 10 y 11:** ambos autores tienen commits y PRs observados; las revisiones y la modalidad final requieren acreditación. El repo es público y `main` está protegida. Sigue pendiente licencia explícita y publicación de `v1.0` con artefacto; ni el APK local ni la compilación de CI equivalen a dicho release. Para la defensa se necesita demo en vivo y plan B grabado. La investigación y las preguntas individuales se cubren en el guion; practicar la defensa no se puede comprobar por Git.
- Los PDF y diapositivas del curso y el PDF de fuentes NASA ya presentes en el árbol base no se añaden de nuevo. Su disponibilidad anterior no establece permiso de redistribución; corresponde al responsable consultar a sus titulares. La propuesta y los créditos están en [docs/propuesta.md](propuesta.md) y [docs/creditos.md](creditos.md).

| Criterio | Evidencia | Pendiente o límite |
|---|---|---|
| Proceso, 20 | [Spec y BDD](../spec/), [trazabilidad](traceability.md), [bitácora de errores y correcciones](bitacora_ia.md), [PR #4](https://github.com/Mattz02/ProyectoFinalApps/pull/4) integrado en `dce6c82`, `main` protegida | GitHub no registra una revisión formal para el PR #4 en la consulta. Confirmar atribución, modalidad y acceso docente; no atribuir una revisión ausente. |
| Producto, 20 | [Arquitectura y SOLID](arquitectura.md), MVVM/Provider, composición por inyección y SQLite transaccional; explorador y planificador offline, F10 | Android es la plataforma de entrega. No se incluyen mapa satelital, timeline, galería, elevación gráfica ni exportación. |
| Calidad y CI, 15 | [CI del PR](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47968720783) y [CI del merge](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47969451938) verdes. [Evidencia histórica](../evidencias/M09-release-local.md): 185/185 host (incluye 13/13 arquitectura), 15/15 SQLite Android; cobertura 88,0 % global y 94,6 % dominio | Las mediciones históricas de 2,608 s hasta mapa y 3,480 s hasta respuesta de punto fueron en AVD con sobrecarga de ADB; TalkBack parcial. No se extrapolan a teléfono físico. |
| Agentes/MCP, 15 | Perfiles versionados, [MCP](mcp.md), [skill invocada y bitácora](bitacora_ia.md), [ensayo M08](agent_evaluation.md) con evaluación ciega del supervisor | 30/30 y 30/30 en ambos brazos, 4/4 en arquitectura y mantenibilidad. 51 s frente a 388 s; no hubo mejora de corrección observada. La skill no se evaluó contra un control. |
| Seguridad, 10 | [Modelo de amenazas](seguridad.md), `.env.example`, validación, hashes y [procedencia NASA](data_provenance.md) | No se inspeccionaron ni copiaron credenciales o bases de sesiones. No se ejecutó una auditoría nueva de secretos en el historial. Licencia y redistribución aún requieren revisión. |
| Investigación, 10 | [Geometría, fuentes, resultados y límites](investigacion.md); evaluación controlada y errores de infraestructura documentados en M08 | No es navegación certificada ni una conclusión general sobre la orquestación. |
| Documentación/defensa, 10 | [README](../README.md), [retrospectiva](retrospectiva.md), [rúbrica y guion](../evidencias/M09-checklist-defensa.md), [guía de ejecución](GUIA_EJECUCION_DEMO.md), APK M07 y P0 privados | Practicar el gesto de zoom, grabar/reproducir el video completo y acordar con el docente el requisito de `v1.0` sin publicar los APK. |

## Recuperación y conservación

- Inventario: 275 rutas originales. Cuatro ya eran idénticas; tres documentos de Git eran distintos y se conservaron en su versión actual. Seis entradas no versionadas se retuvieron como referencias privadas: cinco parches históricos (no reaplicados) y un auxiliar de NASA; el PDF de NASA versionado permanece en `references/nasa/`. Otras 262 entradas correspondían a `mars-release-backup`, incluidas entradas privadas. Los dos resúmenes de ejecución requeridos por los manifiestos se copiaron después de cotejar sus SHA-256; las credenciales y bases de sesiones se dejaron en `restaurado`.
- El respaldo reconstruido queda fuera de Git en `~/MarsExplorer-Recovery/mars-release-backup`; el detalle está en `~/MarsExplorer-Recovery/auditoria-recuperacion.tsv`. Pasaron los SHA-256 independientes de ambos APK, los paquetes públicos, las entregas selladas (manifiestos internos y externos), la entrega incompleta en cuarentena y los manifiestos de evidencia de las tres corridas. Se comprobó el mapa A/B ya autorizado; no se abrió el holdout ni se reejecutó M08.
- Material de presentación: `~/MarsExplorer-Presentacion/` (`APK/`, `Evidencia/`, `Documentacion/` y esta guía). El video es histórico. Mantén esa carpeta local: los encadenamientos de Git y CI se comparten por enlace; no uses `git add -A` desde la raíz para agregar worktrees ni evidencia privada.
- Recuperación nueva: código `main` sin cambios en `lib/`, assets, Android y lockfile frente al commit de construcción `52a028d`. AVD gráfico Android 17 arrancó; se verificó el APK en modo avión sin red y se ejecutó la fuente desde el proyecto principal con Flutter 3.47.5 / Dart 3.13.4. Las dos rutas **Demo Gale A** y **Demo Gale B** quedaron guardadas para la comparación. El APK release volvió a instalarse después de la prueba de fuente.

## Transferencia privada al portátil

Con un medio privado de tu elección, copia solo estos elementos respetando los nombres y rutas relativas dentro de `~/MarsExplorer-Presentacion/`:

- `APK/MarsExplorer-M07-52a028d-release.apk` y su `.sha256`.
- `APK/MarsExplorer-P0-2d626df-release.apk` y su `.sha256`.
- `Evidencia/M09-demo-visual-offline-playback.mp4` (respaldo histórico; practica/graba la demo final si hace falta).
- `Mars_Explorer_Defensa_Final.pdf` (copia local para presentar). El [guion de defensa](../evidencias/M09-checklist-defensa.md) sí viaja por Git.

En el portátil verifica `cd ~/MarsExplorer-Presentacion/APK && sha256sum -c -- *.apk.sha256`. No copies la carpeta de recuperación, el holdout ni bases de sesión; no hacen falta para ejecutar o defender la app. El LCOV histórico detallado se conserva en `~/MarsExplorer-Recovery/mars-release-backup/M07-final-lcov.info`; para la entrega se versionan los totales verificados de cobertura, no rutas locales del archivo.
