// ПЗ № 31: вимір запиту «мої тварини» без індексу і з індексом pets(owner_id, created_at).
// Час виконання – з EXPLAIN (ANALYZE) PostgreSQL для 300 випадкових власників.
import { readEnv } from '../src/config/env.js';
import { createDatabase } from '../src/config/database.js';

const SAMPLES = 300;
const INDEX = 'pets_owner_id_created_at_idx';
const db = createDatabase(readEnv().DATABASE_URL, { poolMax: 1, statementTimeoutMs: 600_000 });
const [owners] = await db.query(
  `SELECT id FROM users WHERE email LIKE '%@bench.local' ORDER BY random() LIMIT ${SAMPLES}`);

async function measure(label) {
  const times = []; let node = '';
  for (const { id } of owners) {
    const [[row]] = await db.query(`EXPLAIN (ANALYZE, FORMAT JSON)
      SELECT id, owner_id, name, species, breed, created_at FROM pets
      WHERE owner_id = :id ORDER BY created_at DESC LIMIT 50`, { replacements: { id } });
    const plan = row['QUERY PLAN'][0];
    times.push(plan['Execution Time']);
    const scan = /"Node Type":"(Index Scan|Seq Scan|Bitmap Heap Scan|Index Only Scan)"/;
    node = JSON.stringify(plan.Plan).match(scan)?.[1] ?? node;
  }
  times.sort((a, b) => a - b);
  const pick = p => times[Math.min(times.length - 1, Math.floor(times.length * p))].toFixed(3);
  process.stdout.write(`${label.padEnd(26)} plan=${node.padEnd(12)} median=${pick(0.5)} ms  p95=${pick(0.95)} ms\n`);
  return times;
}

const [[{ pets }]] = await db.query('SELECT count(*)::int AS pets FROM pets');
process.stdout.write(`pets rows: ${pets}, owners sampled: ${owners.length}\n`);
await db.query(`DROP INDEX IF EXISTS ${INDEX}`);
await measure('without index (before)');
await db.query(`CREATE INDEX ${INDEX} ON pets (owner_id, created_at)`);
await db.query('ANALYZE pets');
await measure('with index (after)');
await db.close();
