# Go plus what gomobile needs: a JDK for the bindings, Python for the libXray build script.
ARG GO_IMAGE
FROM ${GO_IMAGE}
RUN apt-get update \
    && apt-get install -y --no-install-recommends openjdk-17-jdk-headless python3 \
    && rm -rf /var/lib/apt/lists/*
