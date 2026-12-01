# ---- 1단계: 빌드 (JDK 포함, 크기 큼) ----
FROM eclipse-temurin:21-jdk AS build
WORKDIR /app
COPY gradlew settings.gradle build.gradle ./
COPY gradle gradle
# Windows에서 받은 gradlew의 CRLF 제거 + 실행 권한
RUN sed -i 's/\r$//' gradlew && chmod +x gradlew \
    && ./gradlew --no-daemon dependencies > /dev/null
COPY src src
# 테스트는 CI(GitHub Actions)의 test 잡에서 MySQL과 함께 따로 실행
RUN ./gradlew --no-daemon bootJar -x test

# ---- 2단계: 실행 (JRE만, 크기 작음) ----
FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /app/build/libs/*.jar app.jar
EXPOSE 8111
ENTRYPOINT ["java", "-jar", "app.jar"]