# syntax=docker/dockerfile:1

# This step only runs the RDF4J console (to recreate the repository) and curl (to load
# the data) against the separate triplestore container. It used to be built on
# eclipse/rdf4j-workbench, a whole Tomcat server image that never ran here; a Java 21
# runtime with the RDF4J console is enough.
ARG JRE_IMAGE=eclipse-temurin:21-jre-noble
FROM ${JRE_IMAGE}

VOLUME /data

# from compose args
ARG CONF_REPO
ARG CONF_BRANCH

# The console version. It talks to the triplestore over HTTP, so it does not have to
# match the server version (CL_KG runs a 3.7.7 server, CAP a 5.0.2 one). Changing it can
# change the questions "create memory." asks, which the projects' rdf4j.txt answer in order.
ARG RDF4J_VERSION=3.7.7
ENV RDF4J_VERSION=${RDF4J_VERSION}
ENV CONF_BASE=/opt/conf_base
ENV CONF_DIR=${CONF_BASE}/config/updatetriplestore

ENV WORKSPACE=/opt/OBASK

ENV BUILD_OUTPUT=${WORKSPACE}/build.out

RUN apt-get -qq update && \
    apt-get -qq -y install --no-install-recommends ca-certificates curl unzip && \
    rm -rf /var/lib/apt/lists/*

# The SDK zip also holds the server and workbench web apps and the javadoc; only the
# console (bin/ and lib/) is kept.
RUN curl -sSf -o /tmp/rdf4j.zip -L https://download.eclipse.org/rdf4j/eclipse-rdf4j-${RDF4J_VERSION}-sdk.zip && \
    cd /opt && \
    unzip -q /tmp/rdf4j.zip && \
    rm /tmp/rdf4j.zip && \
    cd /opt/eclipse-rdf4j-${RDF4J_VERSION} && ls && \
    rm -rf war docs && \
    apt-get -qq -y purge unzip

RUN mkdir -p $CONF_BASE $WORKSPACE

COPY --chmod=755 process.sh /opt/OBASK/process.sh

CMD ["/opt/OBASK/process.sh"]
