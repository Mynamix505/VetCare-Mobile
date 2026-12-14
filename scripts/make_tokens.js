// Токени власників для k6 (тестові фікстури, підписані тим самим JWT_SECRET, що й API).
import { readEnv } from '../src/config/env.js';
import { createDatabase } from '../src/config/database.js';
import { createTokenService } from '../src/services/authService.js';

const count = Number(process.argv[2] ?? 500);
const config = readEnv();
const db = createDatabase(config.DATABASE_URL, { poolMax: 1 });
const [rows] = await db.query(
  `SELECT id FROM users WHERE email LIKE '%@bench.local' ORDER BY id LIMIT ${count}`);
const tokens = createTokenService(config.JWT_SECRET, '2h');
process.stdout.write(JSON.stringify(await Promise.all(rows.map(r => tokens.sign({ id: r.id, role: 'owner' })))));
await db.close();
