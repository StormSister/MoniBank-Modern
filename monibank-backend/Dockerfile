FROM maven:3.9.11-eclipse-temurin-21 AS build
WORKDIR /build
COPY pom.xml .
RUN mvn -B -DskipTests dependency:go-offline
COPY src ./src
RUN mvn -B clean verify

FROM eclipse-temurin:21-jre-jammy
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10001 --system monibank \
    && useradd --uid 10001 --gid 10001 --system --home-dir /app --create-home monibank
WORKDIR /app
COPY --from=build /build/target/monibank-modern-backend-*.jar /app/monibank-modern-backend.jar
COPY --chmod=755 docker/entrypoint.sh /usr/local/bin/monibank-modern-entrypoint
RUN sed -i 's/\r$//' /usr/local/bin/monibank-modern-entrypoint
USER 10001:10001
EXPOSE 8081
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD curl --fail --silent --show-error --max-time 4 http://127.0.0.1:8081/api/modern/status >/dev/null || exit 1
ENTRYPOINT ["/usr/local/bin/monibank-modern-entrypoint"]
