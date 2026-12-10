# Secure Shop

Plataforma backend compuesta por API Gateway, Users Service (NestJS), Products Service (FastAPI), Orders Service (Spring Boot), PostgreSQL y MySQL. Este repositorio también contiene `sakai-react`; esta guía describe exclusivamente los servicios backend e infraestructura.

## Requisitos

- Docker Desktop y Docker Compose v2.
- Node.js 22 y npm para scripts locales y Users Service.
- Java 21 para ejecutar Orders Service fuera de Docker.
- Bash, `curl` y `jq` para [scripts/seed.sh](scripts/seed.sh).
- OpenSSL para generar claves locales.

## Configuración local y certificados

1. Crea la configuración local: `Copy-Item .env.example .env`.
2. Sustituye en `.env` todos los valores de ejemplo por secretos aleatorios locales. No guardes `.env` ni claves privadas en Git.
3. Genera certificados locales desde la raíz: `node scripts/setup-local-tls.mjs`.
4. La CA para solicitudes HTTPS queda en `credentials/public/ca.crt`; las claves privadas locales permanecen bajo `credentials/private/` y están excluidas de Git.
5. Para que el Product Service inicialice su catálogo demo durante el arranque, activa `PRODUCT_ENABLE_SEED=true` en `.env`.

## Orden de inicialización

Desde una terminal Bash en la raíz del proyecto:

```bash
docker compose down -v
docker compose up -d --build --wait
docker compose --env-file .env exec -T users node dist/database/bootstrap-client-role.js
docker compose --env-file .env exec -T users node dist/database/seed.js
```

El seed de productos se ejecuta durante el arranque si `PRODUCT_ENABLE_SEED=true`. Para crear el pedido demo por HTTPS y comprobar integridad, define la contraseña del usuario demo administrador en la sesión local (no en Git) y ejecuta:

```bash
export SEED_ADMIN_PASSWORD='contraseña-local-del-usuario-demo'
./scripts/seed.sh
```

El script busca `mgomez` y `PROD-001`, crea el pedido mediante `POST /api/v1/orders` y omite duplicarlo en posteriores ejecuciones. Consulta `GET /api/v1/orders/integrity` mediante el gateway en `https://localhost:8443`.

## Pruebas automatizadas

Las pruebas no se ejecutan automáticamente desde esta guía. Para ejecutarlas manualmente:

```bash
cd order
./mvnw -B verify
cd ../ms-users-nestjs
npm ci
npx vitest run
```

Las pruebas de gateway se ejecutan con `node --test api-gateway/tests/rate-limit.integration.test.mjs` desde la raíz. El workflow [CI](.github/workflows/ci.yml) define jobs de verificación Maven/Vitest, Gitleaks y smoke test de Compose para los Pull Requests y los pushes a `main`. Los checks aparecen en la pestaña **Checks** del Pull Request; la obligatoriedad de protección de rama depende de la configuración del repositorio.

## Evidencias y reportes

Las ubicaciones esperadas para resultados generados y el estado de disponibilidad están descritos en [docs/evidencias/README.md](docs/evidencias/README.md). Los reportes Surefire/Failsafe aparecen en `order/target/surefire-reports/` y `order/target/failsafe-reports/` después de ejecutar Maven; los logs de CI y el resultado de Gitleaks se consultan en GitHub Actions. No se incluyen reportes ni capturas ficticias.

## Documentación técnica

- [Guía de pedidos](docs/GUIA-PEDIDOS.md)
- [Mitigaciones de seguridad](docs/GUIA-MITIGACIONES.md)
- [Matriz STRIDE](docs/STRIDE.md)
- [Compose](docs/GUIA-DOCKER-COMPOSE.md)
- [CI/CD y Render](docs/GUIA-CI-CD-RENDER.md)
