# Etapa 1: compilación del backend (spec 021).
# Se usa Maven de la imagen (mismo resultado que el wrapper ./mvnw, que
# sigue siendo el método en local); los tests se ejecutan en la máquina,
# no aquí, porque necesitan la base de datos corriendo.
FROM maven:3.9-eclipse-temurin-17 AS compilacion

WORKDIR /app

# Capa de dependencias primero para cachear mejor los cambios de código.
COPY pom.xml ./
RUN mvn -B -q dependency:go-offline || true

COPY src ./src
RUN mvn -B -DskipTests package

# Etapa 2: imagen mínima de ejecución con solo el JRE.
FROM eclipse-temurin:17-jre-jammy AS ejecucion

WORKDIR /app
COPY --from=compilacion /app/target/backend-0.0.1-SNAPSHOT.jar app.jar

# Las imágenes de productos (spec 013) se montan como volumen en /app/imagenes.
EXPOSE 8081

ENTRYPOINT ["java", "-jar", "app.jar"]
