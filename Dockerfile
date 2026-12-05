# step 1: build sveltekit app
ARG NODE_VERSION
FROM node:${NODE_VERSION}-bookworm AS builder
WORKDIR /app
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN PNPM_VERSION="$(node -p 'require("./package.json").devEngines.packageManager.version')" \
    && cd /usr/local && npm install --global "pnpm@$PNPM_VERSION"
COPY . .
RUN pnpm install --frozen-lockfile

ARG ORIGIN=http://localhost:3000

ENV NODE_ENV=production
ENV ORIGIN=${ORIGIN}
ENV BODY_SIZE_LIMIT=1000000
ENV DATABASE_URL=file:/app/data/db.sqlite
RUN pnpm prisma:generate
RUN pnpm build
RUN pnpm prune --prod

# step 2: copy sveltekit build output to a new image
FROM node:${NODE_VERSION}-bookworm
WORKDIR /app
RUN mkdir data/
VOLUME data/
COPY --from=builder /app/build build/
COPY --from=builder /app/static static/
COPY --from=builder /app/generated/prisma generated/prisma/
COPY --from=builder /app/prisma.config.ts prisma.config.ts
COPY --from=builder /app/prisma prisma/
COPY --from=builder /app/node_modules node_modules/
COPY --from=builder /app/package.json package.json
COPY --from=builder /app/server.js server.js

ARG ORIGIN=http://localhost:3000

# step 3: start the server
ENV NODE_ENV=production
ENV ORIGIN=${ORIGIN}
ENV BODY_SIZE_LIMIT=1000000
ENV DATABASE_URL=file:/app/data/db.sqlite

EXPOSE 3000

CMD [ "sh", "-c", "node node_modules/prisma/build/index.js migrate deploy && node server.js" ]
