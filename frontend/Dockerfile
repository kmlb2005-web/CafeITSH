# Etapa 1: compilación de Flutter web (spec 021).
# Imagen de la comunidad con Flutter 3.47.2, la misma versión usada en
# local (Dart 3.13.2), para que el build sea reproducible.
FROM plugfox/flutter:3.47.2 AS compilacion

WORKDIR /app

# Dependencias primero para cachearlas mientras cambia el código.
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . .

# MODO_APP: cliente (PWA) o panel interno (spec 018).
# API_BASE_URL: el backend se publica en el 8081 del host.
ARG MODO_APP=cliente
ARG API_BASE_URL=http://localhost:8081
RUN flutter build web --release \
    --dart-define=MODO_APP=${MODO_APP} \
    --dart-define=API_BASE_URL=${API_BASE_URL}

# Etapa 2: nginx sirve los archivos estáticos.
FROM nginx:alpine AS ejecucion

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=compilacion /app/build/web /usr/share/nginx/html

EXPOSE 80
