# Runyard's runner image: the open-source core runner (crawlee-cloud/crawlee-cloud, packages/runner-v2) at a pinned
# commit, with Runyard's defaults and the documented RUNYARD_* settings (entrypoint.sh).
# Published by .github/workflows/publish.yml as ghcr.io/runyard-cloud/runner. Build locally:
#   docker build -t runyard-runner .
ARG CORE_COMMIT=a11eb9d47e904d8753853ed5a473628841046f15

# node:22-slim, pinned by digest (bump deliberately)
FROM mirror.gcr.io/library/node:22-slim@sha256:bb1bfa8eeb0ecbb463fc52f1b689d147b73f53cc57ab6cf0d22eb27504e27070 AS build
ARG CORE_COMMIT
WORKDIR /src
ADD https://github.com/crawlee-cloud/crawlee-cloud.git#${CORE_COMMIT} /src
RUN npm ci --ignore-scripts --workspace=@crawlee-cloud/runner-protocol --workspace=@crawlee-cloud/runner-v2 --include-workspace-root=false \
  && npm run build --workspace=@crawlee-cloud/runner-protocol \
  && npm run build --workspace=@crawlee-cloud/runner-v2 \
  && npm prune --omit=dev --workspace=@crawlee-cloud/runner-v2 --include-workspace-root=false

FROM mirror.gcr.io/library/node:22-slim@sha256:bb1bfa8eeb0ecbb463fc52f1b689d147b73f53cc57ab6cf0d22eb27504e27070
ARG CORE_COMMIT
ENV NODE_ENV=production RUNNER_DATA_DIR=/data
WORKDIR /app
COPY --from=build /src/node_modules ./node_modules
COPY --from=build /src/packages/runner-protocol/package.json ./node_modules/@crawlee-cloud/runner-protocol/package.json
COPY --from=build /src/packages/runner-protocol/dist ./node_modules/@crawlee-cloud/runner-protocol/dist
COPY --from=build /src/packages/runner-v2/package.json ./
COPY --from=build /src/packages/runner-v2/dist ./dist
COPY entrypoint.sh /usr/local/bin/runyard-runner
COPY LICENSE NOTICE /app/licenses/
COPY --from=build /src/LICENSE /app/licenses/crawlee-cloud-LICENSE
# runs as the image's unprivileged node user; /data is created owned by it so a fresh named volume inherits that
RUN mkdir -p /data && chown node:node /data
USER node
VOLUME ["/data"]
LABEL org.opencontainers.image.title="Runyard runner" \
      org.opencontainers.image.description="Runs Runyard Actors on your own machines." \
      org.opencontainers.image.source="https://github.com/runyard-cloud/runner" \
      org.opencontainers.image.revision="${CORE_COMMIT}" \
      org.opencontainers.image.licenses="LicenseRef-Runyard-Runner AND MIT"
ENTRYPOINT ["/usr/local/bin/runyard-runner"]
