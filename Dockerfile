# Rayuwa - Blood Bank & Donor Management System
# Runs the built WAR on Tomcat 11 with Java 21, the same versions as the
# Eclipse project at home.
FROM tomcat:11-jre21-temurin-noble

# keep the JVM inside the memory the free plan gives the service
ENV JAVA_OPTS="-Xmx300m -Xms128m"

# remove Tomcat's own example pages
RUN rm -rf /usr/local/tomcat/webapps/*

# ROOT.war makes the application answer at / instead of /rayuwa
COPY rayuwa.war /usr/local/tomcat/webapps/ROOT.war

EXPOSE 8080
