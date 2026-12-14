# Especificación 021 — Dockerización de backend y frontend

- **Estado:** aprobada por el usuario el 13/12/2026 («spec, si lo creas; build de Docker dentro de Docker; puertos 8080/5173 correctos»; plan presentado y autorizado para ejecutar).
- **Prevalencia:** agrega un mecanismo de despliegue en contenedores; no altera reglas de negocio, estados de pedidos, roles, endpoints ni configuración de la aplicación. Sigue vigente todo lo demás (specs 009/010 y anteriores, y las migraciones de la spec 020).
- **Fuentes relacionadas:** `AGENTS.md`, `docs/AGENTS.md`, `.specify/memory/contitution.md`, `docs/bitacora-desarrollo.md`, `database/docker-compose.yml`.

## 1. Objetivo

Crear **una imagen Docker por aplicación** para poder desplegar el sistema completo en contenedores:

- **backend** — Spring Boot empaquetado (`jar`) sobre JRE 17.
- **frontend** — Flutter web compilado sobre `nginx`; **un solo Dockerfile** genera las dos variantes de la spec 018 mediante argumentos de build (`MODO_APP=cliente|panel`).

Todo orquestado con el compose existente, sin tocar código Java ni Dart.

## 2. Decisiones

- **Distribución: una imagen por aplicación** (no una imagen combinada): reconstrucción independiente por parte y estándar de contenedores (una app por contenedor).
- **Compilación de Flutter dentro de Docker** (etapa multietapa con la imagen de la comunidad `plugfox/flutter:3.47.2`, misma versión Flutter/Dart 3.13.2 que la usada en local, para que el build sea reproducible); no se usa `build/web` compilado en local.
- **Puertos del host:** `3000` para la PWA del cliente y `5173` para el panel interno (ADMIN/CAJA/COCINA). Ambos ya figuran en `cafeitsh.cors.origenes-permitidos` de `application.yaml`, por lo que **no se modifica ese archivo**. (El plan original usaba `8080` para la PWA, pero ese puerto lo tiene ocupado `tnslsnr` —Oracle TNS Listener— en la máquina de desarrollo; `3000` es la siguiente opción ya permitida por CORS, decisión del usuario el 13/12/2026.)
- **Base de datos desde el contenedor:** la URL en `application.yaml` apunta a `localhost` (correcto para desarrollo en local). En el contenedor se sobreescribe con la env var `SPRING_DATASOURCE_URL=jdbc:postgresql://postgres:5432/cafeitsh_db` (relaxed binding de Spring Boot), **sin editar el yaml**; `postgres` es el nombre del servicio en la misma red de Compose.
- **Ubicación de los servicios de la app:** se agregan a `database/docker-compose.yml` (mismo proyecto de Compose = misma red, `depends_on` efectivo y **volumen `postgres_data` conservado**; mover el compose a la raíz cambiaría el nombre del proyecto y ocultaría los datos migrados en la spec 020).
- **Secretos:** `DB_PASSWORD` se interpola desde `database/.env` (sin citar su contenido) y `JWT_SECRET` se pasa desde la shell; sin ella el arranque del contenedor falla con un mensaje claro (`:?` de Compose).
- **Imágenes de productos (spec 013):** directorio `imagenes` del backend montado como volumen en `/app/imagenes` para que sobreviva la recreación del contenedor.
- **Tests:** se empaqueta con `-DskipTests` dentro de la imagen (la suite necesita la BD corriendo y se ejecuta en local, como hasta ahora). La verificación obligatoria sigue siendo `mvnw.cmd test` y `mvnw.cmd package` en la máquina.
- **Puerto del backend:** `8081` publicado en el host, igual que en desarrollo.

## 3. Cambios técnicos

### 3.1 Archivos nuevos

| Archivo | Contenido |
|---|---|
| `backend/Dockerfile` | Multietapa: `maven:3.9-eclipse-temurin-17` → `mvn -B -DskipTests package` (el wrapper `./mvnw` sigue para local); `eclipse-temurin:17-jre` → jar en `/app`, expone `8081` |
| `backend/.dockerignore` | Excluye `target/`, `imagenes/`, `.git` |
| `frontend/Dockerfile` | Multietapa: `plugfox/flutter:3.47.2` → `flutter pub get` y `flutter build web --release --dart-define=MODO_APP=… --dart-define=API_BASE_URL=…`; `nginx:alpine` sirve `build/web` |
| `frontend/nginx.conf` | Sirve `/usr/share/nginx/html` en el puerto 80 (Flutter usa *hash routing*; el fallback a `index.html` es inocuo) |
| `frontend/.dockerignore` | Excluye `build/`, `.dart_tool/`, `android/`, `.git` |
| `specs/021-dockerizacion/spec.md` | Esta especificación |

### 3.2 Orquestación (`database/docker-compose.yml`)

Tres servicios nuevos junto a `postgres` (que no se modifica):

- **`backend`**: build `../backend`, puerto `8081:8081`, env `SPRING_DATASOURCE_URL`, `DB_PASSWORD`, `JWT_SECRET` (obligatoria), volumen `../backend/imagenes:/app/imagenes`, `depends_on: postgres`, `restart: unless-stopped`.
- **`frontend-cliente`**: build `../frontend` con `MODO_APP=cliente`, puerto `3000:80`, `depends_on: backend`.
- **`frontend-panel`**: build `../frontend` con `MODO_APP=panel`, puerto `5173:80`, `depends_on: backend`.

### 3.3 Flujo de uso

```cmd
:: desde database/ (Docker Desktop encendido)
docker compose build
docker compose up -d
docker ps          :: 4 contenedores running
```

## 4. Fuera de alcance

- Cambios en lógica de negocio, estados, transiciones, roles o endpoints.
- Modificar `application.yaml` (CORS, datasource, puertos) o `configuracion_api.dart`.
- Borrar volúmenes (`postgres_data`, `mysql_data`) o datos existentes.
- Dockerizar el APK Android (sigue compilándose con `flutter build apk` en local).
- CI/CD, registro de imágenes (Docker Hub/GHCR) y despliegue en servidor remoto.
- Cambiar la estrategia de migraciones o el mecanismo de autenticación.

## 5. Criterios de aceptación

- `docker compose build` desde `database/` construye las 3 imágenes sin errores.
- `docker compose up -d` deja **4 contenedores `running`**: `cafeitsh-postgres`, `backend`, `frontend-cliente`, `frontend-panel`.
- `http://localhost:3000` sirve la PWA del cliente y `http://localhost:5173` el panel; login real por rol en ambos contra el backend en `:8081`.
- Flyway aplica las migraciones desde el contenedor y `ddl-auto: validate` no reporta diferencias (los datos de la spec 020 intactos).
- `mvnw.cmd test` → 215 pruebas, 0 fallos y `mvnw.cmd package` → **BUILD SUCCESS** en local (sin cambios de código).
- Subida de imagen de producto desde el panel sobrevive la recreación del contenedor (volumen montado).
- Documentación sincronizada: esta spec y `docs/bitacora-desarrollo.md`.

## 6. Pruebas

- Verificación manual en vivo: login de CLIENTE en `:3000` y de ADMIN/CAJA/COCINA en `:5173`, consumo del menú y creación de un pedido.
- Suite completa del backend (215 pruebas) en local, sin cambios, para confirmar que la dockerización no alteró el código.
- `docker compose config` para validar la interpolación de variables y `docker ps` + logs (`docker compose logs backend`) ante cualquier fallo de arranque.
