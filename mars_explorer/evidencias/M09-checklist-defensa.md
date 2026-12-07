# M09 — checklist y defensa del candidato local

## Matriz de cierre — 7 dic. 2026, candidato `52a028d`

Fuente: `Proyecto_Final.pdf`, pp. 2–7. Los pesos no son una nota pronosticada.

| Rúbrica | Peso | Evidencia verificable | Pendiente |
|---|---:|---|---|
| Proceso | 20 | Propuesta, SDD/BDD, PR #1–#3 integrados; test RED recuperado intacto y bitácora de errores reales | Revisión humana y CI de M07; confirmar modalidad con docente |
| Producto/arquitectura | 20 | Explorador de dos rovers, retícula, editor, CRUD SQLite y F10 (simular y comparar); [arquitectura](../docs/arquitectura.md) | No F08, F09 ni F11–F16 |
| Calidad/automatización | 15 | Formato y análisis limpios; 185/185 host, 13/13 arquitectura, 15/15 SQLite Android; LCOV 88,0 % global, 94,6 % dominio | CI nuevo y cualquier validación en dispositivo físico |
| Agentes/interoperabilidad | 15 | MCP y hot reload reales, skill invocada, especialistas, control humano y última corrida pareada con dos entregas selladas verificadas | [Evaluación ciega](../docs/agent_evaluation.md) pendiente; no declarar ganador ni mejora del skill solo por invocarlo |
| Seguridad | 10 | Validación, sin nuevo permiso sensible o de red en release, cuatro hashes, revisión dirigida y APK verificado | Dictamen de redistribución, revisión externa y advisories completos |
| Investigación | 10 | [CRS, geometría, oráculos y límites](../docs/investigacion.md), cálculo F10, decisión sobre F08 | No extrapolar estos modelos a terreno o seguridad operativa |
| Documentación/defensa | 10 | README, retrospectiva, trazabilidad, guion, APK candidato y respaldo P0 locales | Revisión final, grabación/reproducción humana, derechos, tag/release autorizado |

**Obligatorios que todavía requieren acción:** revisión independiente del
PR y CI verde de la cabecera; confirmar acceso docente, modalidad y
evidencia individual de commits/PR/revisiones; licencia y créditos con
términos aprobados; publicación autorizada de `v1.0` con artefacto;
demo y defensa individual con plan B completo. El PDF pide **un** bloque
avanzado, no todos. La orquestación ya generó dos entregas; su
comparación requiere puntuación ciega. Si se presenta evaluación y control
humano como alternativa (p. 3), mostrar la autorización previa, las
paradas por permisos, métricas y esquema de evaluación; confirmar su
aceptación con el docente. MCP es un requisito independiente del bloque.

### Presentación en español (8 diapositivas)

1. **Problema:** trayectorias marcianas dispersas; atlas y expedición hipotética.
2. **Fuentes:** Jezero y Gale, cuatro instantáneas, atribución y limitaciones.
3. **Demostración:** Explorar → planificar → simular → persistir → comparar.
4. **Ciencia aplicada:** CRS marciano, proyección local, Haversine de 3389,5 km, por qué no hay basemap.
5. **Ingeniería:** Clean Architecture por capas, MVVM/Provider, SQLite atómico y offline.
6. **Verificación:** AC15 RED→GREEN, AC16, pruebas Android, hashes y CI del SHA correcto.
7. **Agentes y seguridad:** llamada MCP efectiva, skill, tres errores corregidos; estado honesto del ensayo.
8. **Límites y entrega:** versión candidata y respaldo P0, F08/F09/F11–F16 omitidos, próximos pasos.

Para F10, prepara dos rutas guardadas de **la misma región**. Modifica la
reserva hasta cruzar el límite y explica que el saldo negativo no predice
riesgos. Vuelve a la lista, elige A/B, lee explícitamente **B − A** y aclara
que ninguna ruta se considera «segura». Si usas el APK P0 de respaldo,
omite F10 y anuncia el cambio de artefacto.

[APK y evidencia Android local](M09-release-local.md): flujo offline del
release completado, cinco arranques observados y perfil de pan/zoom y
edición 2/20/200. Hay evidencia parcial de TalkBack; no afirmar audio
verificado ni prueba completa de la app con lector de pantalla.

**Kit antes de salir:** copiar los dos APK, sus archivos `.sha256`, el
clip visual y la captura del simulador a un medio local privado. En el
directorio de copia, ejecutar `sha256sum -c
MarsExplorer-M07-52a028d-release.apk.sha256
MarsExplorer-P0-2d626df-release.apk.sha256`. Comprobar que el candidato
abra sin red en el dispositivo de presentación. Si falla la
demostración en vivo, usar el respaldo P0 para el circuito básico
o el clip breve para mostrar ambos rovers; no presentar ninguno como
verificación de F10 con TalkBack o como una demostración integral.

**Preguntas adicionales:** ¿Por qué los supuestos no se guardan? Son
transitorios y separados de los datos del usuario; mantenerlos fuera de
SQLite evita mezclar hipótesis con la ruta. ¿Por qué A/B deben ser de la
misma región? Es una restricción del caso de uso y no solo del selector.
¿Qué mide UIAutomator? Tiempo observado desde la orden de inicio hasta
ver una jerarquía con mapa, con latencia de sondeo; no mide el primer
frame o el primer gesto. ¿Por qué no se afirma un ganador experimental?
Custodia no equivale a ejecución ni a evaluación ciega.

**Preguntas de verificación para practicar:**

- **¿Qué impide que se guarde media ruta?** La actualización de cabecera
  y reemplazo de puntos se hacen en una transacción SQLite. Una prueba
  fuerza un fallo en un punto intermedio y comprueba el estado anterior;
  otra comprueba integridad referencial y cascada.
- **¿Cómo eliges una coordenada al hacer zoom?** Se invierte la matriz de
  cámara y luego el ajuste, la inversión de Y y la proyección local. Si
  hay un waypoint dentro del radio en pantalla, se copia la coordenada
  exacta de la fuente. El punto añadido sigue siendo hipotético.
- **¿Cómo sabes que los JSON del APK son los mismos?** Se extraen del ZIP
  y se verifican tamaño y SHA-256 contra el manifiesto versionado. La
  compilación no depende de volver a descargar esos archivos.
- **¿Por qué la comparación muestra un número negativo?** La referencia
  es B menos A. Un signo negativo describe menor duración o distancia
  según el modelo, no un riesgo.
- **¿Por qué repetir el ensayo con una política corregida?** La primera
  política rechazó operaciones públicas necesarias. Se guarda ese fallo
  por separado, se verifican las cuatro identidades con fixtures y no se
  deduce corrección del código a partir del éxito del lanzador.

## Borrador histórico — PR #3 antes de integrarse

Fuente local: `Proyecto_Final.pdf`, pp. 2–7; pesos propuestos, no predicción de calificación. Corte: 7 dic. 2026, base de producto revisada `9e08ab73`, PR #3 abierto. No describir un borrador ni una prueba histórica como una entrega final.

| Criterio | Peso | Evidencia disponible | Brecha y próxima acción |
|---|---:|---|---|
| Proceso | 20 | `docs/propuesta.md`, `spec/`, `AGENTS.md`, `docs/bitacora_ia.md`, PR #1–#3 | Acreditar correcciones, revisiones reales y transición de equipo. Consultar al docente cómo se evalúa la modalidad tras la salida; no atribuir revisiones que no sucedieron. |
| Producto y arquitectura | 20 | `lib/{domain,data,presentation}`, `lib/main.dart`; `docs/arquitectura.md`; `docs/api.md` en PR #3 | Corregir AC09/08/21 y validación directa; demostrar el flujo Android offline del candidato. |
| Calidad y CI/CD | 15 | `test/`, `integration_test/`, CI `47728692476`, check estricto de `main`; base local 159/159, arquitectura 12/12 | Falta regresión roja/verde de las correcciones, CI del nuevo SHA, flujo principal automatizado completo y evidencia Android final. |
| Agentes e interoperabilidad | 15 | `docs/mcp.md`, `.opencode/agents/`, skill, `docs/bitacora_ia.md` | MCP sí cuenta con evidencia; comparación controlada no ejecutada. Aprobar protocolo y custodiar holdout antes de empezar. |
| Seguridad | 10 | `.env.example`, `docs/seguridad.md`, validación/SQL parametrizado, permisos de agentes | Auditar candidato y dependencias. Confirmar por separado derechos de JSON rastreados y de APK; no publicar un artefacto no autorizado. |
| Investigación | 10 | `docs/investigacion.md`, `docs/data_provenance.md`, pruebas de geometría y hashes | Mantener límites explícitos y corregir descripción de margen. No ofrecer mapa base real sin alineación demostrada. |
| Documentación y defensa | 10 | README, este guion, capturas históricas en el PR | Conciliar README, completar retrospectiva, créditos/licencia, APK instalado y video de respaldo. Tag y distribución solo con aprobación y derechos. |

El PDF exige al menos tres errores reales del agente. Candidatos documentados en la bitácora: el supuesto incorrecto de que `sdkmanager` estaba en `PATH` en M01, el overflow de editor a 2× detectado por QA y la regla divergente de etiqueta entre dominio y SQLite en M05/M06. Enlazar detección, corrección y verificación; admitir que la prueba de etiqueta se escribió después del arreglo. No contar CRLF como falla del agente sin evidencia.

## Guion de demostración (4–6 min)

1. Identificar dispositivo, SHA y APK; activar modo avión y comprobar que no haya Wi‑Fi ni datos activos. Abrir Perseverance, mostrar un waypoint y créditos, cambiar a Curiosity y distinguir trazo histórico de retícula esquemática.
2. Planificar tres puntos; mostrar distancias por tramo, reordenar y deshacer. Explicar el modelo de esfera, unidades y falta de evaluación de terreno. Si F10 llega a estar verificado, comparar dos rutas de la misma región con los mismos supuestos; si no, omitir la pantalla.
3. Guardar, terminar el proceso, reabrir aún sin red y comprobar la ruta; renombrar **con el teclado**, cambiar puntos, guardar y confirmar la eliminación. Si alguna acción no pasó, mostrar únicamente lo comprobado y explicar la limitación.
4. Mostrar un escenario BDD, su prueba, el PR y el CI del SHA que se demuestra. Mostrar una invocación MCP real o su evidencia registrada y explicar el límite de los permisos. Presentar el resultado comparativo solo si se ejecutó.

Preguntas de defensa: **¿Por qué no WGS84?** Los ejes y datum se contrastan con metadatos marcianos. **¿Por qué Haversine no mide transitabilidad?** Es una distancia de arco esférico entre dos coordenadas; no incorpora topografía ni obstáculos. **¿Quién abre SQLite?** El adaptador de datos compuesto en `main.dart`; la vista llama al ViewModel, no al motor. **¿Cómo se demuestra atomicidad?** Con fallo inducido durante una escritura y verificación del estado anterior, además de cierre/reapertura y FK/cascada. **¿MCP demuestra pruebas?** No: el análisis dirigido prueba una invocación real; los resultados de ejecución y CI se verifican aparte.

**Plan B:** grabar localmente exactamente el flujo que haya pasado, mostrar SHA/fecha/dispositivo y el arranque sin red, ocultar claves y notificaciones, guardar copia de video sin publicar el APK, reproducirla de principio a fin antes de la presentación. Llevar también el LCOV, el log de CI y capturas verificadas para una defensa sin internet.

Para el video completo, instalar y comprobar el APK candidato en el
dispositivo de defensa, desactivar datos/Wi‑Fi y notificaciones, iniciar
grabación con OBS en el escritorio o el grabador del dispositivo y seguir
los cuatro pasos del guion con narración. Guardar MP4 fuera del repositorio
y copiarlo a un segundo medio. Reproducir de principio a fin, incluyendo
audio, sin red en el portátil que se usará para presentar. El clip breve
disponible muestra ambos rovers y el editor, pero no reemplaza esa
grabación completa.

## NFR06 — procedimiento pendiente en Android

En un teléfono identificado, instalar el APK de perfil o release del SHA aprobado, apagar redes, fijar la escala de texto y registrar modelo, API, modo y SHA del APK. Para cada uno de **cinco** ensayos, confirmar que `adb shell am force-stop com.example.explorador_marte` elimina el PID, iniciar desde el mismo punto y medir con video el tiempo hasta que se ve el recorrido y responde el primer gesto. Calcular mediana y rango; `TotalTime` de Activity Manager por sí solo no mide el mapa utilizable. En el mismo dispositivo y modo perfil, capturar una traza Flutter DevTools para una secuencia fija de pan/zoom y edición con 2, 20 y 200 puntos. Anotar frames largos y procedimiento exacto, sin extrapolar del emulador en debug. Las pruebas de TalkBack son separadas.
