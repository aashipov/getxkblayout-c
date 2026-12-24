FROM debian:9 AS base
COPY <<EOF /etc/apt/sources.list
deb http://archive.debian.org/debian/ stretch main contrib non-free
deb-src http://archive.debian.org/debian/ stretch main contrib non-free

deb http://archive.debian.org/debian-security/ stretch/updates main contrib non-free
deb-src http://archive.debian.org/debian-security/ stretch/updates main contrib non-free
EOF

FROM base AS builder
RUN apt-get update && apt-get upgrade -y && apt-get install -y build-essential make libx11-dev libxkbfile-dev && \
    apt-get clean

FROM builder
