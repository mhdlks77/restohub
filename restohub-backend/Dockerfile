# eclipse-temurin is the Eclipse Foundation's free OpenJDK
# 21 is the java version (has to match pom.xml version)
FROM eclipse-temurin:21-jre

# sets the folder that commands will be run from inside the container. This is where the application will be copied to and run from.
WORKDIR /app

#create a new user with limited permissions to run the application
RUN useradd --system --no-create-home --shell /usr/sbin/nologin spring

COPY target/*.jar app.jar

#makes the container run Java as this user instead of root, which is a security best practice
USER spring

EXPOSE 8080

#-XX:MaxRAMPercentage=75.0 is a JVM option that limits the maximum amount of RAM that the Java process can use to 75% of the total available RAM in the container. This is useful in containerized environments where you want to ensure that your application does not consume too much memory and potentially cause out-of-memory errors or affect other processes running in the same container.
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-jar", "app.jar"]