# Production image for the Intech DC VPS (103.77.154.20). Built on the server by deploy.sh.
# NEXT_PUBLIC_* vars are inlined at build time, so .env.production must sit
# in the repo root on the server before building (it is gitignored).
FROM node:22-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
# ponytail: install, not ci — lockfile is written by a newer local npm and ci rejects the drift.
RUN npm install --no-audit --no-fund
COPY . .
ENV NEXT_TELEMETRY_DISABLED=1 NODE_OPTIONS=--max-old-space-size=1536
# Standalone copies .env* into its output; secrets reach the runtime via env_file instead.
RUN npm run build && rm -f .next/standalone/.env*

FROM node:22-slim
WORKDIR /app
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 PORT=3000 HOSTNAME=0.0.0.0
# --chown: ISR writes regenerated pages into .next at runtime as user node.
COPY --from=build --chown=node:node /app/public ./public
COPY --from=build --chown=node:node /app/.next/standalone ./
COPY --from=build --chown=node:node /app/.next/static ./.next/static
USER node
EXPOSE 3000
CMD ["node", "server.js"]
