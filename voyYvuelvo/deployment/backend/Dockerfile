FROM maven:3.9.14-eclipse-temurin-25 AS build
WORKDIR /build
COPY pom.xml ./
COPY infrastructure ./infrastructure
COPY services ./services
RUN --mount=type=cache,target=/root/.m2,sharing=locked mvn -B -ntp -DskipTests package

FROM eclipse-temurin:25-jdk
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /build/infrastructure/eureka-server/target/*.jar ./eureka.jar
COPY --from=build /build/infrastructure/api-gateway/target/*.jar ./api-gateway.jar
COPY --from=build /build/services/ms-usuario/target/*.jar ./ms-usuario.jar
COPY --from=build /build/services/ms-ruta/target/*.jar ./ms-ruta.jar
COPY --from=build /build/services/ms-equipamiento/target/*.jar ./ms-equipamiento.jar
COPY --from=build /build/services/ms-reserva/target/*.jar ./ms-reserva.jar
COPY --from=build /build/services/ms-pago/target/*.jar ./ms-pago.jar
COPY deployment/backend/start-backend.sh deployment/backend/healthcheck.sh ./
RUN sed -i 's/\r$//' /app/*.sh \
    && chmod 755 /app/*.sh \
    && bash -n /app/start-backend.sh /app/healthcheck.sh
USER 10001:10001
EXPOSE 8080 8761
HEALTHCHECK --interval=15s --timeout=20s --start-period=180s --retries=4 \
    CMD ["/app/healthcheck.sh"]
ENTRYPOINT ["/app/start-backend.sh"]
