# syntax=docker/dockerfile:1
# Same Node, Corepack and pnpm versions as the pinned upstream Dockerfile.
FROM docker.io/library/node:26.8.2-trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends python3 make g++ ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && npm install -g corepack@0.36.0 \
 && corepack enable

# Bake the checkout and dependencies into the image instead of mounting source
# or downloading dependencies when the container starts.
ADD --checksum=sha256:3ac7cb2a0b0eafc9b6fb366bb1cc68cf1cea72e7d5e0fc2d55b20be9addc248f https://codeberg.org/artifex10001/omniverse/archive/43c04666796cdce1093cf9a42b0f047895f827dc.tar.gz /tmp/omniverse.tar.gz
RUN mkdir /app \
 && tar -xzf /tmp/omniverse.tar.gz --strip-components=1 -C /app \
 && rm /tmp/omniverse.tar.gz \
 && chown -R node:node /app

USER node
WORKDIR /app
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0
RUN corepack install -g pnpm@9.12.0 && pnpm install --frozen-lockfile

CMD ["pnpm", "dev:all"]
