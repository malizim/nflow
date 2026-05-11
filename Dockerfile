FROM maven:3.9.9-eclipse-temurin-17 AS build
WORKDIR /src
COPY . .

# Build nFlow modules and collect nflow-jetty runtime dependencies.
RUN mvn -B -DskipTests -Dskip.swagger.ui.download=true -pl nflow-jetty -am install \
 && mvn -B -DskipTests -Dskip.swagger.ui.download=true -pl nflow-jetty dependency:copy-dependencies -DincludeScope=runtime -DoutputDirectory=/tmp/deps \
 && mvn -B dependency:get -Dartifact=org.postgresql:postgresql:42.7.5 \
 && cp /root/.m2/repository/org/postgresql/postgresql/42.7.5/postgresql-42.7.5.jar /tmp/deps/

FROM eclipse-temurin:17-jre
WORKDIR /opt/nflow

COPY --from=build /src/nflow-jetty/target/nflow-jetty-*.jar /opt/nflow/app.jar
COPY --from=build /tmp/deps /opt/nflow/lib

EXPOSE 7500

# Defaults can be overridden at runtime.
ENV NFLOW_HOST=0.0.0.0 \
    NFLOW_PORT=7500 \
    NFLOW_PROFILES=nflow.db.postgresql \
    NFLOW_DB_URL=jdbc:postgresql://postgres:5432/infini_pos \
    NFLOW_DB_USER=infini \
    NFLOW_DB_PASSWORD=infini

ENTRYPOINT ["sh", "-lc", "exec java -Dhost=${NFLOW_HOST} -Dport=${NFLOW_PORT} -Dprofiles=${NFLOW_PROFILES} -Dnflow.db.postgresql.url=${NFLOW_DB_URL} -Dnflow.db.postgresql.user=${NFLOW_DB_USER} -Dnflow.db.postgresql.password=${NFLOW_DB_PASSWORD} -cp /opt/nflow/app.jar:/opt/nflow/lib/* io.nflow.jetty.StartNflow"]
