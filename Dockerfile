# Production-образ API (12-Factor: V «Build, release, run», VI «Processes», IX «Disposability»)
FROM node:24.24-alpine3.25 AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

FROM node:24.24-alpine3.25
ENV NODE_ENV=production
WORKDIR /app
# Пакетні менеджери в runtime-образі не потрібні: менша поверхня атаки для Trivy (TD-07).
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
    /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack /opt/yarn-* \
    /usr/local/bin/yarn /usr/local/bin/yarnpkg
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src
USER node
EXPOSE 3000
HEALTHCHECK --interval=10s --timeout=3s CMD wget -qO- http://127.0.0.1:${PORT:-3000}/api/v1/health || exit 1
CMD ["node", "src/server.js"]
