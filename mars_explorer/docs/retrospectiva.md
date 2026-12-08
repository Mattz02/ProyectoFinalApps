# Retrospectiva del proyecto — 8 dic. 2026

**Funcionó:** separar las capas permitió añadir el presupuesto sin tocar los
assets ni la base de datos. Un test independiente y congelado demostró RED
antes de implementar AC15; otro oráculo confirmó el delta AC16. La copia
verificada del APK P0 protegió la demostración antes de reconstruir. El
checkout persistente permitió recuperar los parches sin reescribir Git.

**Lección principal sobre agentes:** medir antes de suponer. Dábamos por
hecho que orquestar especialistas daría código más correcto. El
experimento pareado con evaluación a ciegas no lo respaldó: un agente
único y el flujo orquestado obtuvieron 30/30, con la misma arquitectura y
mantenibilidad, y el agente único tardó 51 s frente a 388 s. La
orquestación costó además dos intentos fallidos por permisos del
lanzador. Para una tarea pequeña y bien especificada, un agente único
con buenas pruebas independientes fue suficiente. No generalizamos esto a
tareas más grandes o ambiguas.

**A mejorar:** comprobar los permisos de cada rol con datos sintéticos
**antes** de la primera corrida, no después del primer fallo. Confiar
menos en el agente que escribe el harness y más en canarios ejecutados.
Incorporar una verificación Android recurrente, incluyendo TalkBack en
equipo físico, mediciones de arranque y CI del commit exacto. El envío de
APK, las licencias y la modalidad de contribución requieren decisión
humana.

**Decisiones que redujeron riesgo:** mantener la retícula sin afirmar
alineación, evitar una migración por un supuesto de sesión, no repetir
accesos a NASA al verificar hashes y no publicar ni mezclar evidencia
de los perfiles históricos con el candidato actual.
