# syntax=docker/dockerfile:1.7
FROM debian:trixie-slim AS builder
ARG H2O_SHA
RUN test -n "$H2O_SHA"
RUN apt-get update && apt-get install -y --no-install-recommends \
    git ca-certificates build-essential cmake pkg-config ninja-build \
    libssl-dev zlib1g-dev libuv1-dev libyaml-dev libwslay-dev \
    libbrotli-dev bison ruby ruby-dev python3 perl && \
    rm -rf /var/lib/apt/lists/*
WORKDIR /src
RUN git clone --filter=blob:none https://github.com/h2o/h2o.git . && \
    git checkout --detach "$H2O_SHA" && \
    git submodule update --init --recursive
RUN cmake -S . -B build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr/local \
    -DWITH_MRUBY=ON && \
    cmake --build build --parallel 4 && \
    cmake --install build
RUN /usr/local/bin/h2o -v

FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates libssl3t64 zlib1g libuv1t64 libyaml-0-2 \
    libwslay1 libbrotli1 libatomic1 && \
    rm -rf /var/lib/apt/lists/* && \
    groupadd --system h2o && useradd --system --gid h2o --home-dir /nonexistent h2o && \
    mkdir -p /var/www/html /etc/h2o
COPY --from=builder /usr/local /usr/local
COPY h2o.conf /etc/h2o/h2o.conf
COPY index.html /var/www/html/index.html
USER h2o
EXPOSE 8080 8443/tcp 8443/udp
ENTRYPOINT ["/usr/local/bin/h2o"]
CMD ["-c", "/etc/h2o/h2o.conf"]
