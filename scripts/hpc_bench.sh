#!/usr/bin/env bash
# ПЗ № 31: оптимізація «до / після» – індекс БД і кеш Redis на 200 000 записах тварин.
set -euo pipefail
export COMPOSE_PROJECT_NAME=vetcare
step() { printf '\n$ %s\n' "$*"; }
mkdir -p hpc
cp .env.example .env
sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 16)/" .env
sed -i "s/^JWT_SECRET=.*/JWT_SECRET=$(openssl rand -hex 32)/" .env
PW=$(grep '^POSTGRES_PASSWORD=' .env | cut -d= -f2)
JWT=$(grep '^JWT_SECRET=' .env | cut -d= -f2)
sed -i "s#^DATABASE_URL=.*#DATABASE_URL=postgres://vetcare:$PW@localhost:5432/vetcare#" .env
docker compose up -d --wait postgres redis
docker build -q -t vetcare-api:hpc . >/dev/null
psql_exec() { docker compose exec -T postgres psql -U vetcare -d vetcare -qAt -c "$1"; }
api() {  # $1 = CACHE_TTL_SECONDS
  docker rm -f api-hpc >/dev/null 2>&1 || true
  docker run -d --name api-hpc --network vetcare_default -p 127.0.0.1:3000:3000 --cpus=1 --memory=256m \
    -e NODE_ENV=production -e LOG_LEVEL=warn -e DB_POOL_MAX=10 -e "CACHE_TTL_SECONDS=$1" -e "JWT_SECRET=$JWT" \
    -e "DATABASE_URL=postgres://vetcare:$PW@postgres:5432/vetcare" -e REDIS_URL=redis://redis:6379 \
    vetcare-api:hpc >/dev/null
  for _ in $(seq 1 30); do curl -sf http://127.0.0.1:3000/api/v1/health/ready >/dev/null && return 0; sleep 1; done
  docker logs api-hpc; return 1
}
run_k6() {  # $1 = label
  k6 run -q --summary-export "hpc/k6_$1.json" -e TOKENS=../hpc/tokens.json load/k6-pets.js > "hpc/k6_$1.txt" 2>&1
  python3 - "$1" <<'PY'
import json, sys
m = json.load(open(f"hpc/k6_{sys.argv[1]}.json"))["metrics"]
d = m["http_req_duration"]; hits = m.get("cache_hits", {}).get("count", 0); n = m["http_reqs"]["count"]
print(f"{sys.argv[1]:<18} rps={m['http_reqs']['rate']:8.1f}  med={d['med']:7.2f} ms  p95={d['p(95)']:7.2f} ms"
      f"  errors={100 * m['http_req_failed']['value']:.2f}%  cache_hit={100 * hits / n:5.1f}%")
PY
}

api 0
step "node scripts/seed.js --bulk 20000   # 20 000 власників × 10 тварин"
node --env-file=.env scripts/seed.js --bulk 20000 | tee hpc/seed.txt
step "node scripts/bench_db.js   # EXPLAIN ANALYZE, 300 випадкових власників"
node --env-file=.env scripts/bench_db.js | tee hpc/db_bench.txt
node --env-file=.env scripts/make_tokens.js 500 > hpc/tokens.json

step "k6 run load/k6-pets.js   # 50 VU × 30 с, 500 різних власників"
{
  # API запускається ДО видалення індексу: під час старту sequelize.sync() відновлює індекс моделі.
  api 0
  psql_exec "DROP INDEX IF EXISTS pets_owner_id_created_at_idx"
  psql_exec "SELECT 'indexes on pets: ' || count(*) FROM pg_indexes WHERE tablename = 'pets' AND indexname LIKE '%owner%'"
  run_k6 A_no_index
  psql_exec "CREATE INDEX IF NOT EXISTS pets_owner_id_created_at_idx ON pets (owner_id, created_at)"
  psql_exec "ANALYZE pets"
  run_k6 B_index
  api 30; run_k6 C_index_cache
} | tee hpc/api_bench.txt

step "SELECT indexdef FROM pg_indexes WHERE tablename = 'pets'"
psql_exec "SELECT indexdef FROM pg_indexes WHERE tablename = 'pets'" | tee hpc/indexes.txt
rm -f hpc/tokens.json
docker rm -f api-hpc >/dev/null
docker compose down -v >/dev/null
