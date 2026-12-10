# Evidencias automatizadas

Este directorio se reserva para artefactos reproducibles asociados al proyecto. No se generaron archivos Surefire/Failsafe, capturas, ni resultados de CI/Gitleaks en la preparación de esta documentación.

| Evidencia | Ubicación o fuente | Disponibilidad |
|---|---|---|
| Maven Surefire | `order/target/surefire-reports/` | Se genera al ejecutar `cd order && ./mvnw -B test`. No incluido en este cambio. |
| Maven Failsafe | `order/target/failsafe-reports/` | Se genera al ejecutar `cd order && ./mvnw -B verify`. No incluido en este cambio. |
| Vitest | salida del job `tests` | Consultar el run del workflow en GitHub Actions. No se ejecutó en esta tarea. |
| Gitleaks | salida del job `gitleaks` | Consultar el run del workflow en GitHub Actions. No se ejecutó en esta tarea. |
| CI y smoke tests | pestaña **Actions** del repositorio | Depende de un run de GitHub Actions; no se atribuye resultado desde aquí. |

Los reportes locales generados no deben añadirse al repositorio si contienen datos de ambiente, secretos o información sensible. En CI, conserva el enlace al run y su commit asociado como evidencia verificable.
