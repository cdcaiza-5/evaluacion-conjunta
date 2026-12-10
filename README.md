# Secure Shop

Plataforma backend compuesta por API Gateway (Traefik), Users Service (NestJS), Products Service (FastAPI), Orders Service (Spring Boot), PostgreSQL y MySQL. Este repositorio también contiene `sakai-react`; esta guía describe los servicios backend y la infraestructura.

## Requisitos

- Docker Desktop y Docker Compose v2.
- Node.js 24 para los scripts locales (`setup-local-tls.mjs`, `seed.mjs`) y Users Service.
- Java 21 para ejecutar Orders Service fuera de Docker.
- OpenSSL para generar claves locales.

## Configuración local y certificados

1. Crea la configuración local: `cp .env.example .env` (en PowerShell: `Copy-Item .env.example .env`).
2. Sustituye en `.env` todos los valores de ejemplo por secretos aleatorios locales. No guardes `.env` ni claves privadas en Git.
3. Genera certificados locales desde la raíz: `node scripts/setup-local-tls.mjs`.
4. La CA para solicitudes HTTPS queda en `credentials/public/ca.crt`; las claves privadas locales permanecen bajo `credentials/private/` y están excluidas de Git.

## Levantar el entorno y cargar datos

Desde la raíz del proyecto, con una base vacía:

```bash
docker compose down -v
docker compose up -d --build --wait
node scripts/seed.mjs
```

[`scripts/seed.mjs`](scripts/seed.mjs) hace todo el seed en orden:

1. Rol de registro, usuarios, roles y menús (users-service).
2. Categorías y productos (product-service, con sello de integridad).
3. Cinco pedidos creados por la API de orders-service para `mgomez` y `lcastro`: 2 `PENDING`, 1 `CONFIRMED`, 1 `COMPLETED` y 1 `CANCELLED`. No se insertan por SQL porque `order_db` rechaza filas sin sello.
4. Comprueba con `GET /api/v1/orders/integrity` que ningún pedido tenga hallazgos.

Se puede repetir sin duplicar pedidos. Las cuentas demo usan la contraseña del seed de users-service; para otra, define `SEED_PASSWORD`. Si `EMAIL_MFA_ENABLED=true`, define también `DEMO_ACCESS_CODE`.

La aplicación queda en `https://localhost:8443`.

## Pruebas automatizadas

Para ejecutarlas localmente:

```bash
cd order
./mvnw -B verify          # unitarias y de integración (*IT, requieren Docker)
cd ../ms-users-nestjs
npm ci
npx vitest run
```

La prueba del gateway necesita el entorno levantado: `node --test api-gateway/tests/rate-limit.integration.test.mjs` desde la raíz.

El workflow [CI](.github/workflows/ci.yml) se ejecuta en cada Pull Request y en cada push a `main` con estos jobs, todos obligatorios para fusionar en `main`:

| Job | Qué verifica |
|---|---|
| Build and smoke test | Levanta el stack con Compose y comprueba HTTPS, redirección, rate limits, mTLS y el rechazo de pedidos por SQL directo. |
| Orders mvn verify | Pruebas unitarias y de integración de Orders Service. |
| Users vitest | Pruebas de Users Service. |
| Secret scan | gitleaks sobre todo el repositorio. |

## Evidencias y reportes

Dónde se encuentra cada evidencia: [docs/evidencias/README.md](docs/evidencias/README.md).

## Documentación técnica

- [Guía de pedidos](docs/GUIA-PEDIDOS.md)
- [Mitigaciones de seguridad](docs/GUIA-MITIGACIONES.md)
- [Matriz STRIDE](docs/STRIDE.md)
- [Compose](docs/GUIA-DOCKER-COMPOSE.md)
- [CI/CD y Render](docs/GUIA-CI-CD-RENDER.md)
