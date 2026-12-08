# M07 — entrega para revisión humana

- **Rama:** `feat/m07-mission-budget`; base remota observada `2d626df`.
  `52a028d` es el commit de aplicación del APK; los commits posteriores son
  de evidencia, documentación y herramientas. No se transfieren resultados
  de CI de otro SHA.
- **Alcance:** F10/AC15–AC16 (simular y comparar expediciones de la misma
  región), AC04 (regresión de selección cartográfica) e integridad de
  instantáneas. El mapa base sigue siendo la retícula; no se incluye F13
  experimental. También incluye las herramientas y el informe del
  experimento de agentes: los scripts `scripts/m08_*` documentan cómo se
  ejecutó y evaluaron los brazos; ninguna solución experimental está en
  `lib/`.
- **Evidencia local:** 185/185 host, incluyendo 13/13 de arquitectura;
  15/15 SQLite Android. LCOV 2353/2675 global (88,0 %) y 244/258
  dominio (94,6 %). [APK y verificación offline](../evidencias/M09-release-local.md);
  [captura F10](../evidencias/M09-presupuesto.png), [trazabilidad](traceability.md)
  y [defensa](../evidencias/M09-checklist-defensa.md).
- **Estado externo observado:** el repositorio es público, `main` está
  protegida a `2d626df` y no hay PR M07. El supervisor confirma acceso
  docente y revisiones y ejecuta el flujo de integración. Las entregas
  ciegas, logs, credenciales, bases de sesiones y APK siguen fuera de Git.

## Crear el PR

Ejecutar como supervisor desde el worktree M07 después de revisar el
diff. No usar `--force` ni empujar directamente a `main`.

```bash
git status --short --branch
git diff --check 2d626df..HEAD
git log --oneline 2d626df..HEAD
git push --set-upstream origin feat/m07-mission-budget

gh pr create --repo Mattz02/ProyectoFinalApps --base main \
  --head feat/m07-mission-budget \
  --title 'feat: simulate and compare Mars expedition budgets' \
  --body 'F10 / AC15–AC16 y regresión AC04. Presupuesto de misión, comparación B − A, integridad de instantáneas y evidencia Android offline. Local: 185/185 host, 13/13 arquitectura incluidas, 15/15 SQLite Android. Revisar mars_explorer/docs/cierre_m07.md y mars_explorer/evidencias/M09-release-local.md. Sin implementar F13 ni publicar APK.'
```

## Integrar solo con aprobación y CI del SHA correcto

```bash
PR="$(gh pr view feat/m07-mission-budget \
  --repo Mattz02/ProyectoFinalApps --json number --jq .number)"
gh pr diff "$PR" --repo Mattz02/ProyectoFinalApps
gh pr checks "$PR" --repo Mattz02/ProyectoFinalApps --watch
gh pr view "$PR" --repo Mattz02/ProyectoFinalApps \
  --json headRefOid,baseRefName,reviewDecision,mergeStateStatus
```

Después de la aprobación independiente y el CI verde sobre la cabecera
revisada, usar el botón protegido de GitHub o, si el repositorio permite
merge commit, ejecutar como supervisor:

```bash
REVIEWED_SHA="$(gh pr view "$PR" --repo Mattz02/ProyectoFinalApps \
  --json headRefOid --jq .headRefOid)"
test "$(git rev-parse HEAD)" = "$REVIEWED_SHA" &&
  gh pr merge "$PR" --repo Mattz02/ProyectoFinalApps --merge \
    --match-head-commit "$REVIEWED_SHA"
```

El merge no autoriza el release. Verificar el árbol integrado y el
artefacto antes del tag `v1.0`; licencia, autorización de distribución y
publicación del APK quedan a decisión del titular y supervisor.
