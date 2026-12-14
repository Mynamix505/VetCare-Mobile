#!/usr/bin/env bash
# Розгортання стеку в production-режимі (Docker Compose) і перевірка 12-Factor (ПЗ № 17).
# Використовується в CI (.github/workflows/ci.yml, job "docker"); локально потрібен Docker.
set -euo pipefail
export COMPOSE_PROJECT_NAME=vetcare
IMAGE=vetcare-api:local
step() { printf '\n$ %s\n' "$*"; }
ready() { curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$1/api/v1/health/ready"; }
wait_ready() {
  for _ in $(seq 1 30); do [ "$(ready "$1")" = 200 ] && return 0; sleep 1; done
  echo "port $1 is not ready"; return 1
}

# Секрети генеруються під час розгортання і не потрапляють у Git (фактор III).
cp .env.example .env
sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 16)/" .env
sed -i "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" .env
sed -i "s/^ENABLE_NEW_UI=.*/ENABLE_NEW_UI=true/; s/^ENABLE_REMINDERS=.*/ENABLE_REMINDERS=true/" .env

step docker compose --profile app up -d --build --wait
docker compose --profile app up -d --build --wait
docker compose ps --format 'table {{.Service}}\t{{.Image}}\t{{.Status}}'

step curl http://127.0.0.1:3000/api/v1/health/ready
curl -s http://127.0.0.1:3000/api/v1/health/ready; echo
step curl http://127.0.0.1:3000/api/v1/features
curl -s http://127.0.0.1:3000/api/v1/features; echo

# Фактор VIII: процеси без стану – той самий образ запускається в кількох екземплярах.
step "docker run ×2 (горизонтальне масштабування до 3 екземплярів API)"
docker tag "$(docker compose images api -q)" "$IMAGE"
PW=$(grep '^POSTGRES_PASSWORD=' .env | cut -d= -f2)
JWT=$(grep '^JWT_SECRET=' .env | cut -d= -f2)
for port in 3001 3002; do
  docker run -d --name "api-$port" --network vetcare_default -p "127.0.0.1:$port:3000" \
    -e NODE_ENV=production -e "JWT_SECRET=$JWT" -e "DATABASE_URL=postgres://vetcare:$PW@postgres:5432/vetcare" \
    -e REDIS_URL=redis://redis:6379 "$IMAGE" >/dev/null
done
for port in 3000 3001 3002; do wait_ready "$port"; echo "instance :$port ready=$(ready "$port")"; done

# Наскрізні тести (ПЗ № 23, вершина піраміди) проти розгорнутого стеку.
step "E2E_BASE_URL=http://127.0.0.1:3000 node --test test/e2e/api.e2e.test.js"
E2E_BASE_URL=http://127.0.0.1:3000 node --test --test-reporter=spec test/e2e/api.e2e.test.js 2>&1 \
  | grep -E '^(✔|✖|ℹ (tests|pass|fail))'

# Фактори IV і IX: відмова підключеного ресурсу та автоматичне відновлення (CR-04).
step docker compose stop redis
docker compose stop redis >/dev/null
sleep 2
echo "ready during Redis outage: $(ready 3000)"
step docker compose start redis
docker compose start redis >/dev/null
wait_ready 3000
echo "ready after Redis restart: $(ready 3000)"

# Фактор IX: коректне завершення за SIGTERM.
step docker stop api-3002
docker stop api-3002 >/dev/null
docker logs api-3002 2>&1 | tail -n 3

# ПЗ № 25: структуровані журнали API – усе, крім успішних запитів (WARN/ERROR, події запуску й Redis).
step "docker compose logs api | jq -c 'select(.status != 200)'"
docker compose logs --no-log-prefix api > api.log 2>&1
grep '^{' api.log | jq -c 'select(.status != 200)' > structured_logs.txt || true
sed -n '1,12p' structured_logs.txt

step docker inspect --format '{{.Config.User}} {{.State.Health.Status}}' "$(docker compose ps -q api)"
docker inspect --format 'user={{.Config.User}} health={{.State.Health.Status}}' "$(docker compose ps -q api)"

# Динамічне сканування безпеки (DAST): OWASP ZAP baseline проти розгорнутого API (KPI K3).
step "zap-baseline.py -t http://api:3000/api/v1/health"
mkdir -p zap && chmod 777 zap
docker run --rm --network vetcare_default -v "$PWD/zap:/zap/wrk:rw" ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py -t http://api:3000/api/v1/health -J zap.json -r zap.html -I 2>&1 \
  | grep -E '^(PASS|WARN|FAIL|INFO|IGNORE)' | tee zap/summary.txt

docker rm -f api-3001 api-3002 >/dev/null
docker compose --profile app down -v >/dev/null
