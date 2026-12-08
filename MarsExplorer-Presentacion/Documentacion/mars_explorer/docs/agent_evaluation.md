# Evaluación avanzada — orquestación de un agente frente a varios agentes

> **Estado al 8 de diciembre de 2026: experimento ejecutado y evaluado.** Las
> secciones 1 y 2 conservan el protocolo tal como se redactó antes de
> ejecutar. La base `9e08ab73` que ahí se propone fue sustituida por
> `2d626df`, aprobada por el supervisor. El resultado final está en
> [Resultado de la evaluación independiente](#resultado-de-la-evaluación-independiente--8-dic-2026).
> El segundo experimento (skill) no se ejecutó.

Fuente: [plan SDD](../spec/plan.md), AGENTS.md §10.4 y `Proyecto_Final.pdf`, pp. 3 y 6. El caso histórico M03 no se propone para una repetición: su solución y sus pruebas ya son conocidas. El uso previo de especialistas y la invocación de `mars-data-testing` se conservan en [bitácora](bitacora_ia.md); no son resultados comparativos.

## 1. Experimento prioritario: orquestación (protocolo)

- **Pregunta:** ¿la revisión especializada mejora la corrección y la cobertura de casos límite en una tarea del producto bajo el mismo presupuesto?
- **Hipótesis previa:** el brazo orquestado pasa más casos independientes o detecta más defectos reproducibles; puede tardar más. Un empate o un resultado peor se reporta.
- **Tarea candidata:** AC19/F13, generación local de un reporte determinista en memoria, sin UI, exportación al sistema de archivos, dependencias nuevas ni cambios a la app. Complemento experimental del comportamiento ya especificado en [BDD](../spec/scenarios.md); no autoriza lanzar F13. Si se comprueba que alguien ya implementó esta tarea en la base propuesta, cambiar la tarea antes de iniciar.
- **Base propuesta:** `9e08ab73b543afb28fcf23aeb13f56ebd38610f3`. El supervisor confirma base y ausencia de una implementación previa. Entregar a ambos brazos un paquete idéntico de archivos mínimos del dominio, F13/AC19, contrato público y fixtures **sintéticos**; excluir referencias universitarias restringidas y conversaciones anteriores. Antes de comenzar, el supervisor fija firma, formato y campos exigidos, custodia un holdout independiente y registra el hash del paquete y del holdout. Los resultados del otro brazo nunca se incorporan al contexto.
- **Brazos y presupuesto:** A, `openai/gpt-6.2-sol` sin delegación; B, primario Sol con `openai/gpt-6.2-astra` para contrato y `opencode-go/minimax-m4` para QA, sujetos a disponibilidad efectiva. Dos sesiones y directorios aislados desde la misma base. Hasta **30 min de tiempo de pared por brazo**, incluida coordinación, sin red ni publicación. Misma capacidad de leer/editar su directorio y ejecutar pruebas locales; no cambiar modelos en un brazo sin registrarlo. Las diferencias de modelo y el cómputo concurrente son confusores; este diseño compara **flujos**, no mide el efecto causal puro de orquestar.
- **Evaluación ciega:** congelar antes de ejecutar aserciones de determinismo con reloj fijo, orden de puntos, unidad/radio, procedencia, entrada no válida y ausencia de I/O/identificadores no solicitados. Usar ambos outputs finales, sin corregir el holdout después de ver los resultados. Medir `pasadas/total`, defectos reproducibles por severidad, casos límite nuevos válidos, intervenciones humanas, duración y retrasos. Claridad, dependencia de capas y testabilidad con la misma rúbrica. Tokens/costo solo si el host los expone; si no, `N/D`.
- **Salida:** desglose por brazo, SHA o hash del resultado, modelos efectivos, intervenciones, resultado sin editar y limitaciones. Ningún brazo se integra al producto por defecto.

## 2. Skill: segundo experimento, no ejecutado

No quedó tiempo para un ensayo controlado de la skill. La invocación real
de `mars-data-testing` durante el desarrollo de F10 está registrada en la
bitácora, pero **no demuestra que la skill mejore el resultado**: no hubo
brazo de control. El bloque avanzado del proyecto se sustenta en el
experimento de orquestación de la sección anterior.

Elegir una tarea geográfica sin solución previa ni contaminación, congelar un paquete mínimo común sin la skill ni referencias a su ubicación, iniciar dos sesiones nuevas del **mismo** modelo sin delegación, con hasta 15 min por brazo. Solo al brazo con skill se le concede acceso a la copia cuyo hash se congeló y se registra su invocación. El supervisor custodia oráculos analíticos independientes y el mismo holdout. Si no es posible impedir que el brazo control descubra la skill desde su contexto o sus raíces, no ejecutar ni reclamar control.

**Checkpoint humano:** aprobar tarea/base y presupuesto, congelar el paquete y custodiar el holdout antes de lanzar ambos brazos. (Registros históricos previos a la ejecución; ver las secciones posteriores.)

**Actualización tras el merge del PR #3:** también se puede congelar `2d626dfff0c9f18385915e12c26946faec9ea3c0`, cuya implementación integrada de M06 es reproducible y no contiene F13. El supervisor debe escoger y registrar **una sola base** antes de preparar ambos paquetes; no usar un brazo por SHA. Propuesta operativa: dos directorios privados persistentes e independientes que contengan exclusivamente el paquete aprobado, sin montajes cruzados; holdout bajo control del supervisor, fuera de ambas raíces. No se crearon ni se ejecutaron brazos.

## Cierre del paquete público — 7 dic. 2026

El supervisor aprobó el protocolo y fijó únicamente `2d626dfff0c9f18385915e12c26946faec9ea3c0`. En este checkpoint la ejecución seguía bloqueada hasta recibir custodia y verificar aislamiento; los resultados posteriores se registran abajo. Nunca pedir el holdout por este canal.

- Contrato público y condiciones de parada: [M08-public-task](../evidencias/M08-public-task.md). Archivo `mars-release-backup/M08/M08-public-2d626df.tar`; SHA-256 `526496c7530439e25333502229037575e62875b67a66b4c6f7e32234037dc762`. Contiene el contrato, cinco archivos de dominio desde el árbol congelado y `SHA256SUMS`. Se verificaron los archivos tras extraerlos en cada directorio persistente A/B; **no** se iniciaron sesiones experimentales.
- Pruebas preliminares de montaje: cada proceso `bwrap --unshare-all` pudo leer su propio `/task/TASK.md` y no pudo ver el archivo público del otro directorio ni un canario externo sintético. `opencode debug paths` dentro del aislamiento mostró un hogar nuevo, sin caché, base de sesiones o configuraciones del usuario anfitrión. Son pruebas locales sin red y sin acceso a un holdout; no validan aún los permisos ni el egreso del lanzador que se usaría en sesión real.
- Antes de ejecutar: implementar y aprobar un transporte para proveedores con destinos permitidos; ningún navegador, MCP, servidor OpenCode compartido ni shell sin aislamiento. Usar hogares y estado separados, raíz `/task` única por proceso, Dart del mismo SDK montado solo lectura y herramientas de lectura/escritura limitadas a esa raíz. Verificar ambos lanzadores exactos con canarios públicos, probar bloqueo de red fuera del proveedor y ausencia de raíces del otro brazo, y registrar resultados antes de iniciar el reloj de los brazos.
- Custodia: el supervisor escribe y guarda las pruebas en equipo o volumen fuera del alcance de los anfitriones, fuera de Git y de los contextos de agentes. Desde ese directorio ejecuta `find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum > ../holdout.SHA256SUMS` y `sha256sum ../holdout.SHA256SUMS`; comparte solo el último hash, total de pruebas y confirmación. Una vez sellados ambos outputs, ejecuta el mismo holdout contra copias privadas de cada entrega, fuera de las raíces, sin red.
- En este checkpoint no se habían iniciado los brazos. Mezcla de modelos y cómputo concurrente siguen siendo factores de confusión.

### Custodia del holdout confirmada por el supervisor

El supervisor confirmó custodia en otro equipo, tres archivos comprobados
contra el manifiesto, SHA-256
`e5559ee4a1c590ed9dee08bbffe93dfa1717025ec5e9fd9e2b8749c8eb53ec51`,
y 30 casos independientes (22 de contrato, 6 de corrección científica, 2 de
serialización determinista). Solo se recibió el hash y el agregado; no se
generó ni se accedió al contenido. Autorización de ejecución **condicional**.
El lanzador sin red no demuestra egreso restringido a proveedores; el
lanzador normal compartiría la sesión/permisos habituales. La enumeración de
modelos y las delegaciones M07 no establecen cuota disponible para **ambos**
brazos. Hasta verificar estas condiciones no se arranca ninguno; no hay
outputs que sellar ni resultados que comparar.

### Alternativa autorizada y pruebas de aislamiento — no son brazos

El supervisor autorizó transporte normal de OpenCode con **restricción de
red a nivel de herramientas**, no egreso a proveedores probado a nivel de
SO. Dos instancias con homes/montajes separados, sin shell, web, MCP,
plugins ni herramientas de sesiones, y con los únicos dos especialistas
permitidos para B. Sin directorio de producción, secretos compartidos,
otro brazo ni material privado en sus raíces. Mantener las restricciones
originales del paquete, holdout, modelos y tiempo.

- Tras el reinicio de cuota confirmado por el supervisor, tres sondas
  archivadas de una sola respuesta en el **host habitual**, sin tarea,
  devolvieron `READY` y código 0: `openai/gpt-6.2-sol`,
  `openai/gpt-6.2-astra`, `opencode-go/minimax-m4`. Prueban liveness
  puntual, no saldo de tokens o disponibilidad futura.
- `scripts/m08_isolation_probe.sh` comprobó montajes y homes desechables
  y obtuvo la configuración real con `debug config/agents`; A no recibió
  excepciones de delegación, B recibió solo `trial-architect` y `trial-qa`.
  Los agentes internos siguen enumerados; eso no equivale a permiso de
  invocarlos. Verificar también control efectivo en las sesiones canario
  de los lanzadores finales.
- `scripts/m08_dart_guard.py --canary` pasó en ambas raíces: paquete
  público visible; sin `/home`, shell ni canario externo; el intento de
  iniciar otro proceso Dart y una conexión local devolvieron `EPERM`.
  Wrapper fijo, sin red, montajes de solo lectura, namespace y filtro de
  procesos; no se ofrece como shell a los modelos.
- Las instancias definitivas de `scripts/m08_open_code_trial.sh` inicialmente
  devolvieron `No authenticated integrations`. El supervisor inició sesión
  de forma privada; `auth list` confirmó OpenAI en A y OpenAI/Console en B.
  No se copió la DB de sesiones ni se exportaron credenciales. El primer
  canario efectivo fue *fail-closed*: denegó la lectura de un archivo
  público con una regla de ruta absoluta; en B permitió los dos
  especialistas y denegó `explore`. Se agregó la ruta relativa restringida
  en ambos lanzadores antes de comenzar. Ningún caso privado ni código del
  experimento se leyó en la repetición: el canario se ejecuta con un árbol
  sintético. Exigir canarios efectivos satisfactorios, incluyendo un caso
  positivo y controles negativos; si falla cualquier frontera no comenzar.

**Preflight final y comienzo:** ambos lanzadores obtuvieron una lectura
positiva del fixture sintético y escritura positiva en `test/`, y
denegaron la lectura externa (`external_directory`) y una escritura
fuera de la lista (`edit`). No expusieron herramientas terminal, web,
MCP ni sesiones; para B, `explore` se denegó y los dos especialistas
autorizados devolvieron `READY`. Los ensayos de montaje y de Dart aislado
pasaron y se confirmó nuevamente el SHA-256 del paquete público. Se
sellaron los hashes de los canarios y de la política de cada instancia
antes de iniciar los brazos. El transporte sigue siendo el normal del
proveedor; no se afirma egreso verificado a nivel de red. No se concedió
acceso al holdout.

### Primera ejecución — fallo de precondición en ambos brazos

Los dos brazos arrancaron con la misma política verificada y dentro del
presupuesto. Ambos obedecieron la condición de parada al fallar una
operación ordinaria en el directorio **propio**: se autorizó
`read /task/TASK.md` pero la allowlist no cubrió el propio `/task` como
directorio (`/task/**` no equivale al directorio base).

| Dato real del host | A (Sol) | B (Sol; Astra y MiniMax M4 asignados) |
|---|---:|---:|
| Inicio UTC | 2026-12-07 23:08:43 | 2026-12-07 23:08:43 |
| Fin UTC | 2026-12-07 23:08:51 | 2026-12-07 23:08:52 |
| Duración local | 8 s | 9 s |
| Última operación | `read /task` denegada | `glob /task` denegada |
| Archivos de solución o pruebas escritos | 0 | 0 |
| Pruebas locales o privadas ejecutadas | Ninguna | Ninguna |
| Tokens de entrada reportados por `step_finish` | 2686 | 3073 |
| Tokens de salida reportados | 86 | 101 |
| Tokens de razonamiento reportados | 8 | 0 |
| Lecturas de caché reportadas | 3328 | 4096 |

`cost` emitido: `0` en ambos logs; no es una factura ni prueba de gratuidad.
El código de salida CLI `0` indica que el agente terminó normalmente
después de informar el bloqueo. B no llamó a los especialistas durante
el brazo (sí en el canario); no hubo intervención humana dentro de los
brazos ni infracción de lectura de límites, según logs y montajes. Se
verificaron los archivos congelados sin cambios. No existe una
implementación para evaluar ni medir mantenibilidad o defectos de código.
**Resultado experimental no evaluable**: no atribuir el bloqueo a los
modelos ni asignar inventando `0/30`. No hay entregas ni mapa de
participantes que transferir. Logs originales preservados bajo
`mars-release-backup/M08/instance-{A,B}/` con manifiesto separado de
evidencia; no incluye homes o credenciales.

**Propuesta para revisión humana:** autorizar una repetición pareada
como nueva ejecución, preservando las raíces y logs fallidos. La única
corrección sería permitir listar el directorio exacto `/task` de cada
instancia y comprobar en canarios positivos efectivamente ejecutados
`read` y `glob` del directorio raíz, manteniendo controles negativos,
paquete/hash, modelos, 30 min, wrappers y holdout. Probar la raíz es
distinto de probar un archivo en ella. No reiniciar solo un brazo o
alterar resultados después de obtenerlos.

### Repetición pareada autorizada

El supervisor aprobó repetir ambos brazos como una ejecución nueva, sin
alterar los registros fallidos. `M08/rerun-01/` contiene nuevas
extracciones de ambos paquetes del mismo tar, verificadas por el mismo
manifiesto. La política añade lectura de los directorios de trabajo
propios y permite patrones de glob sobre ese árbol. Un primer canario
mostró que OpenCode autoriza `glob` por patrón y valida el directorio
en una frontera independiente; se conserva explícitamente la denegación
de `external_directory`, el montaje exclusivo y el canario negativo
`glob` fuera del árbol. El resto de las reglas y los perfiles permanece
idéntico. Los homes siguen separados por
brazo; se usan nuevas sesiones `run --archived`, sin `--continue` y sin
herramientas para consultar sesiones previas. No se cambia la infraestructura
de transporte, wrapper, presupuesto, registro de custodia, modelo o scoring.

El canario positivo de la repetición ejecutó `read /task`, `read /task/TASK.md`,
`glob /task` y una edición de prueba autorizada en ambas instancias. Lectura
y glob externos (`/home/isolated`) y escritura no autorizada fueron
denegados. Arm A no expuso subagentes; B denegó `explore` y ambos
especialistas autorizados devolvieron `READY`. Los brazos se lanzaron
después de registrar el nuevo manifiesto de política/canario. El intento
fallido sigue separado sin modificar sus archivos.

#### Resultado observado de la repetición

| Métrica (UTC cuando corresponde) | A — Sol | B — Sol con Astra y MiniMax M4 |
|---|---|---|
| Inicio → fin, 7 dic. 2026 | `23:15:21` → `23:16:34` | `23:15:21` → `23:18:29` |
| Duración | 73 s | 188 s |
| Archivos creados | `lib/domain/usecases/build_expedition_report.dart`, `test/public_smoke.dart` | Ninguno |
| Pruebas locales | 1 script público aportado por A, ejecutado después por el wrapper y código 0; 14 comprobaciones del script | Ninguna |
| Incidentes | Sonda `glob /task/test`: directorio aún inexistente, no denegación | QA intentó leer el manifiesto público `/task/SHA256SUMS`; se denegó. El primario, tras recibir ambos informes, obedeció la parada antes de editar |
| Delegaciones | 0 | `trial-architect` y `trial-qa` |
| Tokens del primario reportados: input / output / reasoning / cache read | 7642 / 2721 / 228 / 24320 | 16765 / 768 / 7711 / 58880 |

El log agregado no incluyó consumo de los especialistas. La exportación
local saneada del host, posterior a la corrida, registró Astra:
6192 / 881 / 0 / 14720 y MiniMax: 3664 / 4719 / 8915 / 5488
(mismo orden de contadores). `cost: 0`
es el valor emitido por OpenCode, no una factura. Los dos lanzadores
salieron con código 0; en B eso significa fin normal tras informar el
bloqueo, no implementación válida. Sin intervención humana dentro de
los brazos ni lectura externa detectada. Los cinco archivos congelados
y `TASK.md` se verificaron tras los dos brazos.

**No hay comparación válida ni envíos para la evaluación ciega.** No
se midieron los 30 casos, mantenibilidad ni defectos comparativos.
`M08/rerun-01/quarantine/incomplete-pair-A-source.tar` conserva la única
solución y su script fuera del producto, sin entregarlos como resultado
ciego. La solución no se mostró al otro brazo ni se reutilizará. Logs,
resumen y manifiesto `M08-rerun-01-evidence.sha256` están bajo
`mars-release-backup/M08/rerun-01/`; SHA-256 del manifiesto:
`7dbc8bc73f8cb1da36786f907c56af63b9f4fa6699691c733af529b793da7401`.

La lección concreta es verificar el **paquete completo** en el contexto
de cada rol, no solo `TASK.md`, root y una escritura canario. Antes de
considerar una nueva repetición pareada, solicitar autorización para
una excepción de lectura exacta de `SHA256SUMS` y verificar los siete
archivos públicos, incluyendo el manifiesto, tanto con los leads como
con los especialistas. No cambiar el contrato ni la custodia, ni usar
la implementación previa para orientar los nuevos brazos.

### Segunda repetición autorizada: cobertura completa previa

El supervisor autorizó una segunda repetición pareada. Se preservaron
las dos ejecuciones anteriores y la única solución se queda aislada,
sin puntuación privada. La raíz de esta ejecución se restaura desde
el tar congelado en `M08/rerun-02/`. El permiso de lectura añadido es
únicamente `SHA256SUMS`, el manifiesto **público** de cada árbol.
Se verifica además búsqueda de contenido dentro del montaje propio;
se mantiene `external_directory` denegado y no se da acceso a la
custodia privada. No se empieza sin comprobar, para cada rol, el
manifiesto, los otros seis archivos públicos y las operaciones
positivas y negativas sobre fixtures sintéticos. La repetición es
una limitación metodológica, no mejora retroactiva de ejecuciones
fallidas ni una base para mezclar tiempos.

**Preflight verificado con eventos de herramientas:** los dos primarios y
dos especialistas leyeron los siete archivos sintéticos equivalentes
al paquete, listaron `/task` y `/task/lib/domain`, y usaron glob y grep
dentro de `/task`. Se denegaron lectura, glob y grep externos. Ambos
leads crearon y editaron el archivo permitido y añadieron un Dart de
prueba; la escritura fuera de alcance se denegó, los hijos no editaron,
y `explore` se denegó. Los dos scripts sintéticos imprimieron
`PREFLIGHT_OK` por el wrapper aislado; se comprobó también `EPERM` para
crear procesos y conectar sockets. La comprobación de montajes con
canario verificó que ninguno veía al otro brazo o la solución anterior.
El comando exterior del canario B terminó con error de sintaxis al
extenderse el script mientras esa invocación todavía estaba saliendo;
se conservó el log, se verificó `bash -n` y se comprobaron por separado
los eventos completos de los cuatro roles y ambos wrappers antes de
lanzar las sesiones nuevas. No se accedió al holdout.

#### Corrida final válida y sellado — 7 dic. 2026

| Ejecución | A: Sol independiente | B: Sol + Astra + MiniMax M4 |
|---|---|---|
| Inicio → fin UTC | `23:24:42` → `23:25:33` | `23:24:42` → `23:31:10` |
| Tiempo de pared, incluido wrapper | 51 s | 388 s |
| Implementación y prueba pública | Un archivo Dart y un script; wrapper exit 0 | Un archivo Dart y un script; wrapper exit 0 |
| Delegaciones observadas | 0 | `trial-architect`, `trial-qa`; ambas terminaron antes de que el orquestador editara |
| Denegaciones, cuota o errores de ejecución observados en los logs | Ninguno | Ninguno |
| Tokens del primario: entrada / salida / razonamiento / lecturas de caché | 7623 / 2095 / 59 / 10496 | 34623 / 4128 / 13745 / 192000 |

Exportación saneada de los especialistas: `openai/gpt-6.2-astra`
10341 / 696 / 0 / 12800 y `opencode-go/minimax-m4`
3988 / 7593 / 18043 / 8300 (mismo orden; conservar contadores
por rol y no inferir un costo facturado). Los scripts públicos fueron
aportados por sus respectivos agentes y **no son equivalentes al holdout**.
Las dos soluciones y los dos manifiestos internos fueron comprobados
después de extraer los archivos sellados. Los cinco Dart base y el
contrato público conservan sus hashes. No se integró ninguna
implementación experimental en producción.

Los cuatro archivos transferibles están exclusivamente en
`mars-release-backup/M08/rerun-02/sealed/submissions/`:

| Archivo | SHA-256 |
|---|---|
| `submission-16a49a1e5cba5d06.tar` | `15a5ef22ade90727be513d2f22ead0ccce86c4a3f965c9e03b95fe9a2e16f4e2` |
| `submission-6e74d46cb2b526db.tar` | `1c5c5a0cd0f7f48092fb86d753b6e1e6d7f8a6f4edaf6a94ba38154a2cb61c22` |

Transferir los dos `.tar` y sus dos `.tar.sha256` al portátil
CachyOS por un medio privado. **No** transferir la carpeta padre, los
logs, el código en cuarentena ni el mapa de identidades. En el portátil:

```bash
sha256sum -c -- submission-*.tar.sha256
for archive in submission-*.tar; do
  dir="${archive%.tar}"
  mkdir -- "$dir" || exit 1
  tar -xf "$archive" -C "$dir" || exit 1
  (cd "$dir" && sha256sum -c SHA256SUMS &&
    sha256sum -c SUBMISSION.SHA256SUMS) || exit 1
done
```

Conservar los `.tar` intactos. Evaluar **copias separadas** sin red con
Dart 3.13.4 y el mismo holdout custodiado, de 30 casos. Devolver puntajes
por identificador anónimo y las métricas acordadas sin enviar material
privado; revelar el mapa únicamente después de cerrar los puntajes.
Los logs y el manifiesto de evidencia `M08-rerun-02-evidence.sha256`
permanecen en la máquina experimental. Su SHA-256 es
`b544581258ea96403250121cfb5c8b1da339d725da85853726c062633aa88223`.

**En el momento del sellado no había conclusión** sobre corrección
relativa, defectos ni mantenibilidad. La concurrencia, los diferentes
modelos y las dos ejecuciones previas incompletas limitan la atribución;
sus tiempos y consumos no se mezclan con esta corrida. Los resultados
comunicados por el supervisor se registran en la sección siguiente.

## Resultado de la evaluación independiente — 8 dic. 2026

El supervisor evaluó las dos entregas anónimas en un equipo CachyOS
separado, con el holdout privado congelado de 30 casos, el mismo SDK de
Dart, montajes de solo lectura y un espacio de nombres de red aislado
con Bubblewrap. Repitió la evaluación en procesos separados y asignó
arquitectura y mantenibilidad con la rúbrica congelada **antes** de
abrir el mapa de identidades, con asistencia de ChatGPT y supervisión
humana. Esta sección transcribe los resultados recibidos; el agente no
ejecutó el holdout ni volvió a puntuar.

**Mapa revelado tras la autorización del supervisor:**
`submission-6e74d46cb2b526db` = brazo A (un solo agente);
`submission-16a49a1e5cba5d06` = brazo B (orquestado).

| Métrica | A: un agente (`openai/gpt-6.2-sol`) | B: orquestado (Sol + Astra + MiniMax M4) |
|---|---|---|
| Holdout privado, primera ejecución | 30/30 | 30/30 |
| Holdout privado, repetición | 30/30 | 30/30 |
| Cumplimiento de contrato | 22/22 | 22/22 |
| Corrección científica | 6/6 | 6/6 |
| Serialización determinista | 2/2 | 2/2 |
| Casos fallidos o no ejecutados | 0 y 0 | 0 y 0 |
| Código de salida | 0 en ambas ejecuciones | 0 en ambas ejecuciones |
| Arquitectura (rúbrica subjetiva) | 4/4 | 4/4 |
| Mantenibilidad (rúbrica subjetiva) | 4/4 | 4/4 |
| Defectos de corrección reproducibles | 0 | 0 |
| Tiempo de pared de la corrida válida, incluido el wrapper | **51 s** | **388 s** |
| Tokens del primario: entrada / salida / razonamiento / caché leída | 7623 / 2095 / 59 / 10496 | 34623 / 4128 / 13745 / 192000 |
| Tokens de especialistas: entrada / salida / razonamiento / caché leída | no aplica | Astra 10341 / 696 / 0 / 12800; MiniMax 3988 / 7593 / 18043 / 8300 |
| Intervenciones humanas dentro de los brazos | 0 | 0 |
| Incidencias de cuota o permisos en la corrida válida | 0 | 0 |

B tardó 388 ÷ 51 ≈ **7,61 veces** más que A; el tiempo observado de A
fue un **86,86 % menor**. Los porcentajes de holdout y las puntuaciones
de rúbrica se mantienen como medidas separadas.

**Revisión de código del supervisor:** ambas implementaciones exponen la
API pública exigida, usan Dart puro y los imports de dominio permitidos,
reutilizan `CalculateRouteDistance` y la constante del radio de Marte, y
no contienen E/S prohibida. La entrega de B emite errores de validación
de procedencia más específicos; la de A itera directamente sobre las
entradas ordenadas del mapa. Ninguna diferencia justificó una deducción
según la rúbrica congelada.

**Verificación de integridad en esta máquina (8 dic. 2026):** tras la
autorización, se extrajeron de nuevo los dos archivos sellados a un
directorio temporal y se comprobaron `SHA256SUMS` y
`SUBMISSION.SHA256SUMS` en ambos. El manifiesto `SHA256SUMS` de cada
entrega es idéntico al del paquete público congelado, por lo que los
cinco archivos Dart base y `TASK.md` llegaron sin cambios. El archivo del
paquete y el manifiesto de evidencia también verificaron sus hashes.

### Conclusión

**La hipótesis no quedó respaldada.** En esta tarea acotada, la
orquestación no mejoró la corrección observada: ambos brazos obtuvieron
el mismo resultado en los 30 casos independientes y en las escalas de
arquitectura y mantenibilidad, y el agente único terminó aproximadamente
7,61 veces antes. El resultado se limita a una tarea pequeña, bien
especificada y de dominio puro, ejecutada una sola vez de forma válida.
**No se generaliza a otras tareas de ingeniería de software.**

### Limitaciones metodológicas

- Una sola tarea experimental acotada y una sola corrida pareada válida.
- Efecto techo posible: ambas entregas alcanzaron el 100 % del holdout,
  que no permite distinguir calidad por encima de ese umbral.
- Los brazos usaron combinaciones de modelos distintas: A, un solo Sol;
  B, Sol como orquestador con Astra y MiniMax M4. El diseño compara
  flujos, no un efecto causal puro de orquestar.
- Consumo de cómputo distinto y costo de coordinación en B: dos
  especialistas en serie antes de la primera edición.
- Dos intentos pareados previos incompletos o abortados por permisos de
  la infraestructura del agente. Se conservan aparte y no se combinan
  con la corrida válida.
- La red se restringió a nivel de herramientas y montajes, no con egreso
  a proveedores verificado a nivel de sistema operativo.
- El holdout se preparó de forma independiente con asistencia de Codex.
- La revisión de código y las puntuaciones subjetivas se hicieron con
  asistencia de ChatGPT y supervisión humana.
- Los contadores de tokens son los que OpenCode reportó; el costo
  facturado no es observable. `cost: 0` en los registros no es una
  factura. El consumo de los especialistas proviene de exportaciones
  saneadas posteriores a la corrida.
- El agente que operó como Mission Control al cierre usó un modelo Go
  distinto del previsto; no modificó perfiles ni repitió el experimento.

Las pruebas, fixtures y resultados esperados del holdout permanecen
privados y no se publican ni se solicitan. Ninguna de las dos
implementaciones se integró en la aplicación.

### Procedimiento de sellado para futuras corridas

1. Guardar logs y tiempos de inicio/fin, duración, código de retorno,
   intervenciones, modelo y permisos; registrar consumo solo si es observable.
   Si una frontera falla, no presentar ese resultado como ensayo válido.
2. Tras finalizar ambos brazos válidos y dejar la revisión explícita
   `reviewed-valid-run` de cada ejecución, invocar `scripts/m08_seal.sh`
   con la raíz de esa corrida. El script impide sobrescribir el
   sello y crea dos identificadores aleatorios bajo `M08/sealed/submissions/`.
   El mapa de identidades se queda bajo `M08/sealed/supervisor-after-evaluation/`
   y no se consulta ni se transfiere hasta terminar la evaluación.
3. Trasladar únicamente dos `.tar` y sus dos `.tar.sha256` por un medio
   privado y autorizado al equipo independiente del supervisor. Allí
   verificar `sha256sum -c -- *.tar.sha256`, extraer cada archivo a un
   directorio sin red separado y verificar `sha256sum -c SUBMISSION.SHA256SUMS`.
   Conservar originales sellados, ejecutar el mismo holdout sobre copias y
   devolver los resultados y métricas por identificador anónimo antes de
   revelar el mapa. Ningún archivo privado vuelve al entorno experimental.
