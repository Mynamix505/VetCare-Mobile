#!/usr/bin/env bash
# ПЗ № 26: «It works on my machine» – встановлення та запуск у чистому середовищі за README.md.
# Порожній контейнер node:24 без кешу npm і node_modules; код копіюється з Git, а не з робочої папки.
set -euo pipefail
step() { printf '\n$ %s\n' "$*"; }
IMAGE=node:24.24-alpine3.25
docker pull -q "$IMAGE" >/dev/null && docker pull -q node:22-alpine >/dev/null

step "docker run --rm $IMAGE  # чисте середовище, лише файли з git archive"
git archive --format=tar HEAD | docker run --rm -i "$IMAGE" sh -ec '
  mkdir /app && cd /app && tar -x
  echo "node $(node -v) | npm $(npm -v) | $(. /etc/os-release; echo "$PRETTY_NAME")"
  echo "node_modules before install: $(ls -d node_modules 2>/dev/null || echo absent)"
  before=$(sha256sum package-lock.json | cut -c1-16)
  echo "\$ npm ci"; npm ci --no-audit --no-fund 2>&1 | grep -E "^added"
  echo "\$ npm ls --depth=0"; npm ls --depth=0
  echo "\$ npm run lint"; npm run -s lint && echo "ESLint: 0 problems"
  echo "\$ npm test"; npm test 2>&1 | grep -E "^ℹ (tests|pass|fail|skipped)"
  after=$(sha256sum package-lock.json | cut -c1-16)
  echo "package-lock.json sha256: before=$before after=$after"
  [ "$before" = "$after" ] && echo "lock file unchanged by install: yes"'

# Жорстка фіксація версії середовища: на Node.js 22 встановлення має відмовити (engine-strict).
step "docker run --rm node:22-alpine npm ci  # непідтримувана версія Node.js"
git archive --format=tar HEAD | docker run --rm -i node:22-alpine sh -c '
  mkdir /app && cd /app && tar -x && npm ci --no-audit --no-fund 2>&1 | grep -E "EBADENGINE|engine|Required|Actual" | head -n 4
  echo "exit code: $(npm ci --no-audit --no-fund >/dev/null 2>&1; echo $?)"' || true

# Запуск усього стеку за інструкцією README.md (Docker Compose).
step "cp .env.example .env && docker compose --profile app up -d --build --wait"
cp .env.example .env
sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 16)/" .env
sed -i "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" .env
docker compose --profile app up -d --build --wait 2>&1 | tail -n 4
docker compose ps --format 'table {{.Service}}\t{{.Image}}\t{{.Status}}'
step "curl http://localhost:3000/api/v1/health/ready"
curl -s http://localhost:3000/api/v1/health/ready; echo
docker compose --profile app down -v >/dev/null
