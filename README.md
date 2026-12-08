# Mars Explorer — atlas y planificador de expediciones

Proyecto final de **Programación Asistida de Aplicaciones**, USFQ, semestre 2026-10. Defensa: 8 de diciembre de 2026. Inspirado en el reto «Interplanetary Survival Guide: Martian Map» de NASA Space Apps. Aplicación educativa independiente: no es un producto de NASA ni una herramienta de navegación.

**Equipo y aportes verificables:** [Mattz02](https://github.com/Mattz02), autor de los PR de base, exploración y cierre ([#1](https://github.com/Mattz02/ProyectoFinalApps/pull/1), [#2](https://github.com/Mattz02/ProyectoFinalApps/pull/2), [#4](https://github.com/Mattz02/ProyectoFinalApps/pull/4)); [MarinoCobo](https://github.com/MarinoCobo), autor del PR de planificación y persistencia ([#3](https://github.com/Mattz02/ProyectoFinalApps/pull/3)). La modalidad final y la acreditación individual se confirman con el docente; no se atribuyen aprobaciones no registradas.

## Problema y solución

Los datos de los rovers se publican en formatos técnicos dispersos. Mars Explorer permite a estudiantes, docentes y aficionados consultar observaciones con fuente y usar esa exploración para planificar una expedición hipotética. El flujo es gratuito y offline, sin cuentas, backend ni datos personales reales.

- Explora trayectorias históricas de **Perseverance/Jezero** y **Curiosity/Gale–Mount Sharp**, con retícula, zoom, desplazamiento y detalles de puntos de paso.
- Traza expediciones, ordena y deshaz cambios, consulta distancias por tramo y totales. Guarda, reabre, edita y elimina rutas persistidas en SQLite.
- Simula un presupuesto con velocidad, tiempo y reserva configurables. Compara dos rutas guardadas de una misma región con idénticos supuestos y lee la diferencia **B − A**.

![Presupuesto de misión en Android: supuestos y saldo modelado](mars_explorer/evidencias/M09-presupuesto.png)

## Instalar y ejecutar en Android

Entorno verificado: Flutter **3.47.5**, Dart **3.13.4**, SDK Android (plataforma y build-tools 36; NDK 28.2.13676358), Java 25 en el entorno probado y un dispositivo Android o AVD. Abre `mars_explorer/` en VS Code o en una terminal con Flutter y `adb` en `PATH`. Desde la raíz del clon:

```bash
cd mars_explorer
flutter --version
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
flutter run --no-pub -d ID_ANDROID
```

Reemplaza `ID_ANDROID` por el identificador de `flutter devices` (por ejemplo, `emulator-5554`). Sigue la [guía de ejecución](mars_explorer/docs/GUIA_EJECUCION_DEMO.md) para iniciar un emulador visible, usar el APK privado o preparar las rutas de la demo. En la defensa: inspecciona un punto de Perseverance, cambia a Curiosity, crea una ruta de tres puntos, reordena y deshaz, simula el presupuesto, compara dos rutas de Gale y demuestra que los cambios persisten al reabrir sin conexión.

## Arquitectura y ciclo de desarrollo

Flutter/Material 3 presenta la interfaz; `provider` y `ChangeNotifier` soportan MVVM; `sqflite` y `path` soportan la persistencia. En **Clean Architecture**, `domain/` contiene reglas y contratos Dart puros, `data/` adapta assets y SQLite y `presentation/` muestra estados y envía intenciones a los ViewModels. `main.dart` compone las dependencias por constructor. **Repository** permite sustituir la persistencia por dobles de prueba y **Observer** propaga cambios de estado. La apertura compartida de SQLite y las transacciones mantienen coherentes la ruta y sus puntos. SOLID se materializa en responsabilidades separadas y dependencia de contratos. [Diagrama y decisiones](mars_explorer/docs/arquitectura.md) · [Esquema local](mars_explorer/docs/api.md).

**SDD → BDD → TDD:** la [especificación](mars_explorer/spec/spec.md) y los [escenarios](mars_explorer/spec/scenarios.md) fijaron el comportamiento antes de su implementación. El [RED de AC15](mars_explorer/evidencias/M07-budget-red.patch) y la [trazabilidad](mars_explorer/docs/traceability.md) enlazan requisito, prueba, implementación y verificación. CI analiza, prueba y compila Android por PR; `main` está protegida.

## IA, MCP y revisión humana

Mission Control coordinó arquitectura, datos y QA con roles y archivos asignados. M07 documenta consultas a Astra (contratos), DeepSeek V4 Pro (cartografía) y MiniMax M4 (QA). Esos encargos no fueron brazos de M08. Los [perfiles de OpenCode](mars_explorer/.opencode/agents/) y [AGENTS.md](mars_explorer/AGENTS.md) definen responsabilidades y límites. La [bitácora](mars_explorer/docs/bitacora_ia.md) registra aprobaciones humanas y correcciones verificables:

1. Comparar quedó dentro de un diálogo y no en la barra de expediciones. Una prueba de widget no encontró el control; se movió a la barra y se verificó desde la lista real.
2. El redondeo binario generó un saldo negativo diminuto justo en el límite del presupuesto. Se reprodujo en rojo, se estabilizó el cálculo y se verificó que un exceso cercano real se siguiera detectando.
3. Una prueba cartográfica comparó `GeoCoordinate` por identidad en vez de por valor. Se corrigió para comprobar latitud y longitud sin cambiar el oráculo del punto libre.

El [MCP oficial Dart/Flutter](mars_explorer/docs/mcp.md) se usó por stdio para analizar código sin autofix y, en M07, conectar la app Android con DTD y recargarla. Se registraron dos respuestas `Hot reload succeeded`. QA invocó la [skill `mars-data-testing`](mars_explorer/.opencode/skills/mars-data-testing/SKILL.md) para derivar casos independientes de cartografía. El bloque avanzado defendido es **orquestación evaluada**; no se midió el efecto de la skill contra un control.

## Verificación y experimento M08

**Resultados históricos:** 185/185 pruebas host (incluidas 13/13 de arquitectura), 15/15 pruebas Android de integración SQLite, cobertura 88,0 % global y 94,6 % de dominio. En emulador, la mediana hasta ver el mapa fue 2,608 s; la respuesta observada al seleccionar un punto fue 3,480 s, con sobrecarga de ADB. El APK de `52a028d` se verificó offline. El PR #4 se integró en `dce6c82`; el [CI del merge](https://github.com/Mattz02/ProyectoFinalApps/actions/runs/47969451938) pasó. [Evidencia y límites de medición](mars_explorer/evidencias/M09-release-local.md).

En M08 ambos brazos recibieron la misma tarea congelada: generar un reporte determinista en memoria. Un supervisor evaluó las entregas selladas a ciegas en otro equipo, repitió la prueba con los mismos 30 casos privados y después reveló las identidades.

| Brazo | Modelos | Tiempo | Holdout inicial y repetido | Arquitectura y mantenibilidad |
|---|---|---:|---|---|
| A, individual | GPT-6.2 Sol | 51 s | 30/30 y 30/30 | 4/4 y 4/4 |
| B, orquestado | GPT-6.2 Sol, GPT-6.2 Astra, MiniMax M4 | 388 s | 30/30 y 30/30 | 4/4 y 4/4 |

Ningún defecto de corrección reproducible. **La hipótesis de mejora por orquestación no quedó respaldada en esta tarea.** Hubo una única pareja válida, combinaciones de modelos y consumo distintos, costo de coordinación, posible efecto techo y restricciones de red de las herramientas que no equivalen a egreso verificado por el sistema operativo. Se mantuvieron separados los dos intentos incompletos. La preparación y revisión independientes tuvieron asistencia de IA y supervisión humana. No se integraron soluciones experimentales. [Protocolo, integridad y limitaciones](mars_explorer/docs/agent_evaluation.md).

## Ciencia, seguridad y límites

Se empaquetan cuatro instantáneas de NASA/JPL-Caltech MMGIS con [procedencia, convenciones y hashes](mars_explorer/docs/data_provenance.md). La [investigación](mars_explorer/docs/investigacion.md) documenta la latitud planetocéntrica, la longitud este, la proyección local y Haversine sobre una esfera de radio 3 389,5 km, contrastados con referencias independientes. La distancia modelada no es odometría ni prueba de transitabilidad. El presupuesto no modela pendientes, obstáculos, descansos ni vuelta automática.

El [modelo de amenazas](mars_explorer/docs/seguridad.md) cubre assets, entradas, SQLite, agentes y CI: validación, hashes, consultas parametrizadas, transacciones, mínimo privilegio y revisión humana. La app no requiere secretos ([`.env.example`](mars_explorer/.env.example)). Los artefactos privados no se versionan.

No se implementaron mapa satelital, timeline, galería, gráfica de elevación ni exportación. Android es la plataforma de entrega; TalkBack se verificó parcialmente en el emulador, no en dispositivo físico. [Créditos](mars_explorer/docs/creditos.md) · [Retrospectiva](mars_explorer/docs/retrospectiva.md) · [Rúbrica y defensa](mars_explorer/evidencias/M09-checklist-defensa.md) · [Auditoría de entrega](mars_explorer/docs/AUDITORIA_ENTREGA.md). Quedan pendientes la elección de licencia, la autorización de redistribución y el requisito de publicar `v1.0` con artefacto.
