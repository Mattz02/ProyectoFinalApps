# Retrospectiva del candidato — 7 dic. 2026

**Funcionó:** separar las capas permitió añadir el presupuesto sin tocar los
assets ni la base de datos. Un test independiente y congelado demostró RED
antes de implementar AC15; otro oráculo confirmó el delta AC16. La copia
verificada del APK P0 protegió la demostración antes de reconstruir. El
checkout persistente permitió recuperar los parches sin reescribir Git.

**A mejorar:** congelar y proteger un harness de evaluación con egreso
limitado antes de depender de él. Una prueba controlada no se puede reemplazar
por opiniones de agentes o expedientes de CI previos. Incorporar una
verificación Android recurrente, incluyendo TalkBack en equipo físico,
mediciones de arranque y CI del commit exacto. El envío de APK, las licencias
y la modalidad de contribución requieren decisión humana.

**Decisiones que redujeron riesgo:** mantener la retícula sin afirmar
alineación, evitar una migración por un supuesto de sesión, no repetir
accesos a NASA al verificar hashes y no publicar ni mezclar evidencia
de los perfiles históricos con el candidato actual.
