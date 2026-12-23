FROM node:26-trixie-slim AS builder

RUN npm install --ignore-scripts -g pnpm@12.30.1

WORKDIR /app
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml tsconfig.json tsconfig.build.json vite.config.mts vite.cli.config.mts vite.sea.config.mts ./
COPY scripts/ /app/scripts
RUN pnpm install --frozen-lockfile --ignore-scripts

COPY src/ /app/src
COPY cli/ /app/cli
RUN pnpm build

FROM debian:trixie-slim AS base

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates libatomic1 && \
    rm -rf /var/lib/apt/lists/* && \
    useradd --uid 10001 --create-home --shell /usr/sbin/nologin appuser

COPY --from=builder --chown=appuser:appuser /app/node-s3 /app/node-s3
RUN chmod 0755 /app/node-s3
WORKDIR /app

USER 10001

ENTRYPOINT ["/app/node-s3"]

FROM debian:trixie-slim AS mongo-tools

ARG TARGETARCH
# The SHA-256 values below belong to this version. Update them together, from
# https://downloads.mongodb.org/tools/db/full.json
ARG MONGO_TOOLS_VERSION=100.14.1

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl tar && \
    rm -rf /var/lib/apt/lists/* && \
    if [ "$TARGETARCH" = "amd64" ]; then \
      URL="https://fastdl.mongodb.org/tools/db/mongodb-database-tools-debian12-x86_64-${MONGO_TOOLS_VERSION}.tgz"; \
      SHA256="83c9af97b1e88ef390de822e06431f87f8b03216259170921e54a5372a9bf6e5"; \
    elif [ "$TARGETARCH" = "arm64" ]; then \
      URL="https://fastdl.mongodb.org/tools/db/mongodb-database-tools-ubuntu2204-arm64-${MONGO_TOOLS_VERSION}.tgz"; \
      SHA256="670727e163df0ce86978f50ebd5dcd75e345e0027889654c1c0cccf6cd4183d9"; \
    else \
      echo "Unsupported architecture: $TARGETARCH" >&2; exit 1; \
    fi && \
    curl --proto "=https" --tlsv1.2 -fsSL "$URL" -o /tmp/mongo-tools.tgz && \
    echo "$SHA256  /tmp/mongo-tools.tgz" | sha256sum -c - && \
    tar -xzf /tmp/mongo-tools.tgz --strip-components=2 -C /usr/local/bin --wildcards '*/bin/mongodump' && \
    chmod 0755 /usr/local/bin/mongodump && \
    rm -f /tmp/mongo-tools.tgz

FROM base AS db

USER root

RUN apt-get update && \
    apt-get install -y --no-install-recommends postgresql-client mariadb-client && \
    rm -rf /var/lib/apt/lists/*

COPY --from=mongo-tools /usr/local/bin/mongodump /usr/local/bin/mongodump

USER 10001

FROM base AS slim
