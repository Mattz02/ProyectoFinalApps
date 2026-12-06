## Alcance

- Registra la aprobación humana del M00 y conserva la especificación y la arquitectura aprobadas.
- Fija las dependencias Flutter y el lockfile. Conserva el contador, extrae su presentación y prueba las fronteras de arquitectura con un verificador de sintaxis Dart.
- Añade CI en la raíz del repositorio. El supervisor revisó e instaló el workflow fuera del alcance de edición del agente. El archivo coincide byte a byte con el borrador revisado.

## Verificación local

- Instalación de dependencias con lockfile, verificación de formato y análisis estático sin hallazgos.
- 12/12 verificaciones de arquitectura; 13/13 pruebas en total. LCOV: 24/24 líneas instrumentadas del contador; no mide dominio.
- APK Android debug compilado. SHA-256: `9c22385fb8115b83f5df96860c80aec3ba261b5d7f8169419656392087efc9cb`.
- Hot restart local del scaffold Linux. No se añadió adaptador SQLite Linux.

## Revisión / pendientes

- Verificar en el primer run real el check **Analyze, test and build Android** y los artefactos `coverage-lcov` y `android-debug-apk`. Este borrador no afirma CI verde ni AC20 cumplido.
- `main` no tiene protección ni checks requeridos. Los cambios de configuración requieren aprobación separada.
- Esta rama no agrega ni retira material académico rastreado. La decisión de redistribución y de publicar la rama corresponde al supervisor. No se empieza M02 con este PR.
