# Build and test the app once, while the image is built
FROM ubuntu AS build

WORKDIR /src

RUN apt-get update && apt-get install openjdk-17-jdk maven --no-install-recommends -y

ADD . /src

RUN mvn -B clean package
# Same Jetty version as the jetty-maven-plugin in pom.xml
RUN mvn -B dependency:copy -Dartifact=org.eclipse.jetty:jetty-runner:9.4.58.v20250814 -DoutputDirectory=/runner -Dmdep.stripVersion=true

# Only start the finished app at runtime. Cloud Run starts a new instance after
# idle periods, and Sonos does not wait long for the first reply.
FROM ubuntu
LABEL org.opencontainers.image.authors="Michael Dick"

RUN apt-get update \
	&& apt-get install openjdk-17-jre-headless ca-certificates --no-install-recommends -y \
	&& rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=build /runner/jetty-runner.jar /app/jetty-runner.jar
COPY --from=build /src/target/SonosNPROneServer /app/webapp

ENV PORT=8080
EXPOSE 8080

CMD exec java -jar /app/jetty-runner.jar --port $PORT /app/webapp
