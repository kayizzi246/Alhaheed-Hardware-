# The staff panel, for Coolify (or any Docker host).
#
# Built from the repository root, because the package list
# (package-lock.json) lives there:  docker build -f web/Dockerfile .
#
# NEXT_PUBLIC_API_URL is baked into the pages at build time, so it is a
# build argument, not only a runtime setting. In Coolify tick
# "Build Variable" on it.

FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
COPY web/package.json web/
COPY backend/package.json backend/
RUN npm ci --workspace web --include-workspace-root=false --no-audit --no-fund

FROM deps AS build
COPY web web
# public/ may be empty (git keeps no empty folders), so make it here
RUN mkdir -p web/public
ARG NEXT_PUBLIC_API_URL=https://pearlfx.online
ENV NEXT_PUBLIC_API_URL=$NEXT_PUBLIC_API_URL
ENV NEXT_TELEMETRY_DISABLED=1
RUN npm run build --workspace web

# Only what the server needs to run: about a tenth of the full install.
FROM node:20-alpine AS run
WORKDIR /app
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
ENV HOSTNAME=0.0.0.0
COPY --from=build --chown=node:node /app/web/.next/standalone ./
COPY --from=build --chown=node:node /app/web/.next/static ./web/.next/static
COPY --from=build --chown=node:node /app/web/public ./web/public
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s CMD wget -qO- http://127.0.0.1:3000/ >/dev/null || exit 1
CMD ["node", "web/server.js"]
