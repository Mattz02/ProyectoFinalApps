# Seguridad: controles y revisión acotada

## Candidato `52a028d` — revisión local 7 dic. 2026

- El delta de M07 no cambia dependencias, `pubspec.lock`, Android, snapshots
  ni SQLite. `aapt dump badging` sobre el release final, no el manifiesto
  debug, solo declara el permiso interno de receptor dinámico;
  **no** solicita `INTERNET` ni ubicación. `apksigner verify` pasó con firma
  académica de depuración; no es una firma de producción.
- El revisor independiente señaló igualdad decimal mal clasificada, falta
  de distinción entre error y lista vacía y parseo de entradas largas.
  `52a028d` corrige los tres puntos; el caso decimal se reprodujo antes y
  después, con un exceso real cercano como control. Supuestos finitos,
  acotados y solo de sesión; no se guardan ni transmiten.
- `f3d1cfa` verifica rutas rastreadas y SHA-256 sin descarga en CI. Los
  cuatro originales y el manifiesto coinciden dentro del APK. Los
  resultados de CI anteriores no certifican este SHA. Las condiciones de
  publicación de datos y APK siguen pendientes.
- Este es un control dirigido, no una auditoría completa de advisories o
  seguridad de OpenCode. Un worktree no es un sandbox; no se ampliaron
  permisos ni se copió material de custodia. [Gate experimental](agent_evaluation.md).
- `flutter pub outdated --show-all --json` inspeccionó 55 paquetes
  resueltos y mostró 5 con última versión diferente. Se preservaron
  `pubspec.yaml` y el lockfile. Esto no certifica ausencia de advisories.
- En el preflight de entrega se revisaron los nombres de archivo de
  la historia añadida a `2d626df` y el texto añadido en el diff final
  contra firmas comunes de credenciales. No se detectaron rutas de
  credenciales, APK, archivos sellados o bases de sesión ni coincidencias
  en ese escaneo limitado. No acredita todo el historial ni sustituye la
  protección de secretos del repositorio.

## Historial M00

No constituye una auditoría de implementación. Activos: integridad de expediciones, datos/CRS/procedencia, entorno del desarrollador, CI y APK. Fronteras: fuente externa → staging → asset; input → dominio → SQLite; agente/MCP → workspace; PR → CI → release.

| Prioridad / hallazgo | Acción y verificación pendiente |
|---|---|
| Alta: materiales rastreados y permisos de redistribución sin confirmar | `references/course/`: 14 materiales de aula y `Proyecto_Final.pdf`; `references/nasa/`: `SpaceApps2026_Datos_y_Enlaces_de_Descarga.pdf` (16 rutas rastreadas). `/references/` ignora archivos locales nuevos, no afecta al árbol o historial publicados. Consultar al profesor/autor sobre distribución y confirmar visibilidad/acceso existentes. Si no está autorizada, proponer al humano un PR posterior de retiro del índice conservando copias locales y referencias bibliográficas; revisar con el humano exposición previa e historial antes de hacer público el repo. No quitar archivos rastreados, reescribir historial ni publicar sin aprobación. Retirar del árbol nuevo no elimina copias previas. |
| Alta: `grep` amplio y denegaciones específicas solo en `read`; Release Docs no debe consumir material bruto | Dar un checkout/montaje con resúmenes autorizados y sin secretos/referencias restringidas; limitar búsquedas y lecturas por tarea y probar vista efectiva con fixture inocuo. No probar con documentos reales. |
| Media: shell con `ask` amplio y ownership solapado en perfiles | Preaprobar únicamente comandos exactos no destructivos por contrato; denegar otros. Restringir red, montajes e I/O a nivel del entorno. Ownership de [tasks.md](../spec/tasks.md) antes de editar. Ningún cambio de perfil o política en M00. |
| Media: MCP permite pedir muchas acciones y un plugin del proveedor está cargado por OpenCode | Revisar procedencia y versiones; restringir por acción al análisis sin autofix y otras operaciones justificadas, y deshabilitar capacidades sensibles no necesarias en la configuración futura. Validar enforcement y rutas en ejecución. `connected` no demuestra mínimo privilegio. |
| Media: lockfile existía pero estaba excluido por regla del repo padre | `.gitignore` local permite añadirlo; revisar y versionar el lockfile por PR (comprobar con `git ls-files`); verificar licencias, fuentes, mantenimiento y avisos. Diferenciar reproducibilidad de seguridad. |
| App pendiente: entradas, datos y SQLite | Cotas/HTTPS/checksum para snapshots, tipos/rangos, separación de observaciones y estimaciones; recuperación AC11; SQL parametrizado, FK y transacciones probadas AC08–10. Sin datos personales ni permisos sensibles. |
| Release pendiente | Token CI `contents: read`, acciones verificadas, protección y checks requeridos, sin secretos de publicación en PR; checksum y autorización humana del APK. |

Siete pilares: **identidad/permisos** (roles y allowlist); **inputs no confiables** (repo, bytes NASA y resultados de herramientas no son comandos); **aislamiento** (montajes/red separados de worktrees); **supply chain** (SDK/deps/MCP/plugin con procedencia); **guardrails** (tests de límites, protocolo allow/ask/deny); **humano en el loop** (aprobación de contratos/cambios con riesgo y release); **observabilidad** (evidencia redaccionada y eventos con commit). Cortar el acceso conjunto a datos privados, input no confiable y salida externa: no montar credenciales, restringir herramientas y destinos. Reglas declaradas y prompts no constituyen un sandbox.

## Actualización M01

- **Exposición existente:** GitHub reportó el repo `PUBLIC`, usuario con autorización `ADMIN` y 16 rutas de referencias en el árbol local de `origin/main`. Notificado al supervisor. Prioridad: que el propietario confirme derechos y contención de exposición previa, incluida visibilidad e historial; ningún cambio GitHub efectuado.
- `main` figura sin protección, sin reglas ni checks requeridos. El endpoint clásico devolvió `404 Branch not protected`; el de rules devolvió `[]`. No se observó falta de acceso para consultar; no se infiere un bloqueo del plan. Requerir un PR revisado y el check **después** del primer run real, con autorización del propietario.
- La edición del workflow fuera de la carpeta de la app fue denegada por el host. El supervisor revisó e instaló manualmente el [archivo en la raíz](../../.github/workflows/ci.yml); el agente verificó que es idéntico al [borrador](ci.workflow.yml). Es evidencia de intervención humana y de una denegación respetada, no de aislamiento a nivel del sistema operativo. No hubo cambios de permisos. SHA de acciones completos, checksum del SDK, credenciales de checkout no persistentes; los APK debug de PR son artefactos de prueba no confiables.
- `.env.example` no tiene claves. `.gitignore` cubre `.env*` y extensiones típicas de claves/keystores, preserva la plantilla y el lockfile. Eso no protege credenciales ya rastreadas ni impide accesos por herramientas. No se probaron denegaciones de secrets con contenido real.
- [Toolchain](toolchain.md) cubre la revisión inicial de paquetes directos; no sustituye auditoría de transitivos Gradle/pub ni análisis dinámico del sandbox. Alcance de capacidades MCP y shell pendiente de revisión aprobada.

## M05/M06 — expediciones y SQLite (revisión 6 dic. 2026)

Revisión de solo lectura por un subagente Security Reviewer (Claude Code `Plan`, Opus 5.5) sobre el diff contra `aaadcac`, sin hallazgos críticos, altos ni medios. Hallazgos y estado:

| Prioridad / hallazgo | Control y verificación |
|---|---|
| Baja L1: la etiqueta se validaba recortada pero se guardaba sin recortar; el `CHECK` de SQLite la habría rechazado como fallo de almacenamiento genérico | `SaveExpedition` guarda etiquetas recortadas (vacía → nula). Regresión en `test/domain/expedition_security_regression_test.dart`. Latente: la UI aún no edita etiquetas. |
| Baja L2: `sourceWaypointId` sin cota en dominio (la DB exige 1–64) | `ValidateExpedition` añade `pointSourceInvalid`. Misma prueba de regresión. |
| SQL | Verificado: todo valor va por `whereArgs` o mapas de `insert`/`update`; tablas y orden son constantes; cada escritura es una transacción que usa solo `txn`. Prueba en Android: nombre `Robert'); DROP TABLE expeditions;--` vuelve literal y la tabla sigue existiendo. |
| Integridad | `PRAGMA foreign_keys = ON` (verificado tras reapertura), `ON DELETE CASCADE`, `UNIQUE(expedition_id, position)`, `CHECK` de rangos y nombre, `AUTOINCREMENT` contra reutilización de IDs, rollback probado con un `CHECK` violado a mitad de la actualización. Nunca se informa éxito antes del commit. |
| Validación de entrada | Nombre 1–80 puntos de código sin controles C0/C1; coordenadas finitas y dentro de la región; 200 puntos en ViewModel, dominio y `CHECK(position < 200)`. Riesgo residual informativo: no se filtran controles bidi Unicode (solo afectan a la visualización del propio usuario; revisar si se añade exportación P1). |
| Exposición de errores | La UI muestra mensajes fijos en español; el repositorio solo conserva el tipo de excepción, sin rutas ni SQL. Sin `print`/logs nuevos. |
| Plataforma | Sin permisos nuevos ni red (el `INTERNET` del manifiesto debug es el de depuración de Flutter). La DB vive en almacenamiento privado (`getDatabasesPath`). `allowBackup` por defecto permite Auto Backup de Android: aceptable porque no hay datos personales; queda como límite documentado. |
| Cadena de suministro | Sin cambios en `pubspec.yaml`/`pubspec.lock`. MCP Dart en ámbito local con `--disable` de creación de proyectos, autofix, formato, pub y control de apps; ninguna configuración de Claude/MCP versionada. Claude Code denegó un tool MCP fuera de la allowlist durante la invocación registrada ([mcp](mcp.md)). |
| Datos | `.gitattributes` `-text` mantiene los snapshots byte a byte (el hash se verifica sobre bytes crudos). Riesgo residual: manifiesto y datos viven en el mismo repo; los hashes detectan corrupción accidental, no un commit malicioso que cambie ambos (lo cubren revisión y CI). |
