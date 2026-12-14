# cafeITSH ☕

Sistema de pedidos anticipados para la cafetería del Instituto Tecnológico
Superior de Huauchinango (ITSH).

Proyecto académico desarrollado en equipo, guiado por especificaciones
(Spec-Driven Development).

## Estado actual

| Sprint | Módulo | Estado |
|---|---|---|
| 0 | Flyway, seguridad JWT y autenticación/usuarios | ✅ Completado |
| 1 | Menú: categorías y productos | ✅ Completado |
| 2 | Pedidos (horario/ventana configurable) | ✅ Completado |
| 3 | Caja (pago, cancelación, corte) | ✅ Completado |
| 4 | Cocina (En preparación → Listo → Entregado) | ✅ Completado |
| 5 | Cierre (documentación de endpoints y revisión de CORS) | ✅ Completado |
| 6–11 | Frontend Flutter (cliente + panel interno) | ✅ Completado |
| — | Ampliaciones 007–022 (roles, rediseños, imágenes, PostgreSQL, Docker, pestañas) | ✅ Completado |

El plan está en [docs/sprints.md](docs/sprints.md), el historial de cierres
en [docs/bitacora-desarrollo.md](docs/bitacora-desarrollo.md) y cada módulo
tiene su especificación en [specs/](specs/).

## Tecnologías

| Componente | Tecnología |
|---|---|
| Backend | Java 17 + Spring Boot 4.1.2 (Maven Wrapper) |
| Base de datos | PostgreSQL 17 en Docker Compose; migraciones con Flyway |
| Autenticación | JWT (jjwt 0.13.0), contraseñas con BCrypt |
| Frontend | Flutter/Dart (app cliente + panel web interno) |
| Contenedores | Docker Compose (base, backend y los dos frontends) |

## Estructura del proyecto

```text
cafeITSH/
├── AGENTS.md            # Reglas operativas del proyecto (léer antes de trabajar)
├── README.md
├── docs/                # Reglas, plan de sprints, bitácora, PDFs de pantallas
├── specs/               # Especificación de cada módulo (fuente de verdad)
├── .specify/memory/     # Constitución del proyecto
├── database/            # docker-compose.yml + .env (este último NUNCA se sube)
├── backend/             # API REST de Spring Boot (puerto 8081)
└── frontend/            # Proyecto Flutter (app cliente e interna)
```

## Requisitos

- Git
- Docker Desktop (levanta base, backend y frontends)
- Java 17 + variables de entorno (solo para correr el backend a mano o pruebas)
- Flutter SDK (solo para desarrollar o regenerar el frontend)

## Cómo correr el proyecto (forma recomendada)

Con Docker arriba **no hace falta** compilar nada a mano: un solo comando
levanta la base de datos, la API y las dos webs.

```cmd
git clone https://github.com/kmlb2005-web/CafeITSH.git
cd CafeITSH\database
copy .env.example .env
rem Edita .env y pon tus valores reales (nunca se sube a Git)
docker compose up -d --build
```

> `JWT_SECRET` y `DB_PASSWORD` se leen de `database/.env`; sin ellos
> Compose no levanta el backend (te lo avisa con un mensaje claro).

### Servicios y puertos

| Servicio | Contenedor | URL / puerto |
|---|---|---|
| PostgreSQL 17 | `cafeitsh-postgres` | `localhost:5432` |
| Backend (API) | `cafeitsh-backend` | `http://localhost:8081` |
| PWA del cliente | `cafeitsh-frontend-cliente` | `http://localhost:3000` |
| Panel interno (ADMIN/CAJA/COCINA) | `cafeitsh-frontend-panel` | `http://localhost:5173` |

Para ver cambios de interfaz en los contenedores: `docker compose build <servicios>`
+ `docker compose up -d <servicios>` desde `database/`, y un F5 normal
(`nginx.conf` sirve con `Cache-Control: no-cache`).

**Cuentas de prueba:** el primer ADMIN se crea con `ADMIN_CORREO` y
`ADMIN_PASSWORD` en `database/.env` (solo si la tabla está vacía).

### Aplicación Android (APK)

```cmd
cd frontend
flutter build apk --release --dart-define=MODO_APP=cliente
```

El APK se genera en `frontend/build/app/outputs/flutter-apk/app-release.apk`.
Opciones de compilación:

- `MODO_APP=cliente` → app del CLIENTE (la que se instala en el celular).
- `MODO_APP=panel` → panel web interno (ADMIN/CAJA/COCINA), para `flutter build web`.
- `--dart-define=API_BASE_URL=http://<IP-del-servidor>:8081` → **obligatorio en
  un celular físico**, porque `localhost` sería el propio teléfono.

## Desarrollo a mano (sin Docker para backend/frontends)

### Variables de entorno del backend

En la misma ventana de terminal antes de correr Maven:

```cmd
set DB_PASSWORD=<valor de DB_PASSWORD de tu database/.env>
set JWT_SECRET=<secreto de al menos 32 caracteres>
```

Opcionales para crear el primer ADMIN al arrancar con la tabla vacía:
`ADMIN_CORREO` y `ADMIN_PASSWORD`.

### Arrancar el backend

```cmd
cd backend
mvnw.cmd spring-boot:run
```

La API queda disponible en `http://localhost:8081`.

### Pruebas (obligatorio antes de cerrar una tarea)

Backend:

```cmd
cd backend
mvnw.cmd test
mvnw.cmd package
```

Requieren PostgreSQL arriba y las variables anteriores.

Frontend:

```cmd
cd frontend
flutter analyze
flutter test
```

## Trabajo en equipo por ramas

El modelo es **`main` + una rama por sprint**:

- `main` = código estable; siempre pasa `mvnw.cmd test` y `mvnw.cmd package`.
- Cada sprint se desarrolla en su propia rama `sprint-N-nombre`
  (por ejemplo `sprint-2-carrito`).

Flujo por sprint:

1. `git pull origin main` — siempre empezar de lo más reciente.
2. Leer `docs/sprints.md` (el plan) y `specs/<tu-sprint>/spec.md`.
3. **Sin spec aprobada no se implementa.**
4. `git checkout -b sprint-N-nombre origin/main`
5. Implementar y ejecutar `mvnw.cmd test` + `mvnw.cmd package`.
6. `git add .` → `git commit -m "Sprint N: <descripción>"` →
   `git push -u origin sprint-N-nombre`
7. Integrar a `main` (merge o PR) y actualizar `docs/bitacora-desarrollo.md`.

### Reglas duras del repositorio

- **Nunca subir `database/.env`** ni ningún secreto (excluido en `.gitignore`).
- Código, comentarios y documentación en **español**.
- No editar migraciones de Flyway ya aplicadas: siempre crear una `V(n+1)` nueva.
- Consultar `AGENTS.md` (raíz) y `docs/AGENTS.md` para el detalle de las reglas.

## Documentación

- [AGENTS.md](AGENTS.md) — estado real del repo y comandos rápidos
- [docs/AGENTS.md](docs/AGENTS.md) — reglas detalladas del proyecto
- [docs/sprints.md](docs/sprints.md) — plan acordado de sprints (compartido por todo el equipo)
- [docs/bitacora-desarrollo.md](docs/bitacora-desarrollo.md) — historial de sprints cerrados
- [docs/endpoints-api.md](docs/endpoints-api.md) — catálogo de endpoints de la API
- [specs/](specs/) — especificaciones funcionales
- `.specify/memory/contitution.md` — constitución del proyecto
