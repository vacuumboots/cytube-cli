# syntax=docker/dockerfile:1

FROM ubuntu:24.04 AS builder

ARG BLOOD_VERSION=0.0.30

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git clang lld \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version "${BLOOD_VERSION}"
ENV PATH="/root/.blood/bin:${PATH}"

WORKDIR /src
COPY package.blood package.lock *.blood ./

RUN blood test \
    && blood build cytube_cli.main --release -o /usr/local/bin/cytube-chat

FROM ubuntu:24.04 AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && (id -u 1000 >/dev/null 2>&1 || useradd --uid 1000 --create-home --shell /usr/sbin/nologin cytube)

COPY --from=builder /usr/local/bin/cytube-chat /usr/local/bin/cytube-chat

USER 1000:1000
ENTRYPOINT ["/usr/local/bin/cytube-chat"]
CMD ["--help"]
