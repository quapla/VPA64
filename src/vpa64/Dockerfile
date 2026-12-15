# Entwicklungsumgebung als Container:
#   docker build -t vpa64-dev .
#   docker run --rm -v "$PWD":/work -w /work vpa64-dev ./build.sh
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
COPY setup-ubuntu.sh /tmp/setup-ubuntu.sh
RUN sh /tmp/setup-ubuntu.sh && rm -rf /var/lib/apt/lists/*
