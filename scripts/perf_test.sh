#!/usr/bin/env bash
# ПЗ № 24: нагрузочне та стрес-тестування API (k6) на production-образі.
# Один екземпляр API з обмеженням ресурсів (1 CPU, 256 MiB, пул БД = 5 з’єднань) –
# щоб точка злому відтворювалась і узгоджувалась із ресурсами сервера клініки.
set -euo pipefail
export COMPOSE_PROJECT_NAME=vetcare
step() { printf '\n$ %s\n' "$*"; }
mkdir -p perf
cp .env.example .env
sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 16)/" .env
sed -i "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" .env
PW=$(grep '^POSTGRES_PASSWORD=' .env | cut -d= -f2)
JWT=$(grep '^JWT_SECRET=' .env | cut -d= -f2)

docker compose up -d --wait postgres redis
docker build -q -t vetcare-api:perf . >/dev/null
docker run -d --name api-perf --network vetcare_default -p 127.0.0.1:3000:3000 \
  --cpus=1 --memory=256m -e NODE_ENV=production -e "JWT_SECRET=$JWT" -e LOG_LEVEL=info -e DB_POOL_MAX=5 \
  -e "DATABASE_URL=postgres://vetcare:$PW@postgres:5432/vetcare" -e REDIS_URL=redis://redis:6379 \
  vetcare-api:perf >/dev/null
for _ in $(seq 1 30); do curl -sf http://127.0.0.1:3000/api/v1/health/ready >/dev/null && break; sleep 1; done
step "docker run --cpus=1 --memory=256m -e DB_POOL_MAX=5 vetcare-api"
docker inspect --format 'cpus={{.HostConfig.NanoCpus}} memory={{.HostConfig.Memory}}' api-perf
k6 version

# Збір CPU/RAM контейнерів кожні ~2 с (вузьке місце: CPU, RAM чи пул БД).
( while true; do
    docker stats --no-stream --format '{{.Name}},{{.CPUPerc}},{{.MemUsage}}' \
      | sed "s/^/$(date +%s),/" >> perf/docker_stats.csv
  done ) & STATS=$!

step "k6 run load/k6-load.js   # Load Testing: 100 VU × 1 min"
k6 run --summary-export perf/load_summary.json load/k6-load.js 2>&1 | tee perf/load.txt
docker logs api-perf > perf/api_load.log 2>&1

step "k6 run load/k6-stress.js # Stress Testing: 50 → 2000 VU, then Recovery"
date +%s > perf/stress_start.txt   # для зіставлення часового ряду k6 з docker stats
K6_WEB_DASHBOARD=true K6_WEB_DASHBOARD_EXPORT=perf/stress_report.html \
  k6 run --summary-export perf/stress_summary.json --out csv=perf/stress_raw.csv.gz \
  --system-tags=scenario,status,name \
  load/k6-stress.js 2>&1 | tee perf/stress.txt || echo "k6 stress thresholds crossed (expected at breakpoint)"
kill "$STATS" || true

python3 load/aggregate.py perf/stress_raw.csv.gz perf/stress_timeseries.csv
rm -f perf/stress_raw.csv.gz
{
step "docker inspect api-perf  # процес не перезапускався, OOM не було"
docker inspect --format 'restarts={{.RestartCount}} oom={{.State.OOMKilled}} status={{.State.Status}}' api-perf
step "curl /api/v1/health/ready  # після стресу"
curl -s -w ' http=%{http_code} time=%{time_total}s\n' http://127.0.0.1:3000/api/v1/health/ready
} 2>&1 | tee perf/perf_tail.txt

# ПЗ № 25, роль Analytics: статистика зі структурованих журналів запитів.
docker logs api-perf > perf/api_stress.log 2>&1
step "jq: запити за рівнем, статусом і маршрутом (структуровані журнали)"
grep '^{' perf/api_stress.log | jq -r 'select(.event=="http_request") | "\(.level) \(.status) \(.route)"' \
  | sort | uniq -c | sort -rn | tee perf/log_analytics.txt
grep '^{' perf/api_stress.log | jq -c 'select(.level!="INFO")' > perf/log_warn.jsonl || true
sed -n '1,5p' perf/log_warn.jsonl | tee perf/log_warn_sample.txt
echo "WARN/ERROR records: $(wc -l < perf/log_warn.jsonl)" | tee -a perf/perf_tail.txt
gzip -f perf/api_stress.log perf/log_warn.jsonl

docker rm -f api-perf >/dev/null
docker compose down -v >/dev/null
