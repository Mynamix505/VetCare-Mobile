// Наповнення БД релізу 2.0. Демо-користувачі owner/vet/admin (паролі – зі змінних середовища)
// і, з --bulk N, N власників по 10 тварин для бенчмарку індексів і кешу (ПЗ № 31).
// Запуск: node --env-file=.env scripts/seed.js [--bulk 20000]
import { readEnv } from '../src/config/env.js';
import { createDatabase } from '../src/config/database.js';
import { defineModels } from '../src/models/schema.js';
import { hashPassword } from '../src/utils/password.js';

const PETS_PER_OWNER = 10;
const config = readEnv();
const db = createDatabase(config.DATABASE_URL, { poolMax: 2, statementTimeoutMs: 600_000 });
const { User, Pet } = defineModels(db);
await db.sync();

const demo = [
  ['owner@vetcare.ua', 'owner', process.env.SEED_OWNER_PASSWORD ?? 'Owner-demo-2026'],
  ['vet@vetcare.ua', 'vet', process.env.SEED_VET_PASSWORD ?? 'Vet-demo-2026!'],
  ['admin@vetcare.ua', 'admin', process.env.SEED_ADMIN_PASSWORD ?? 'Admin-demo-2026'],
];
for (const [email, role, password] of demo) {
  const [user, created] = await User.findOrCreate({
    where: { email }, defaults: { role, passwordHash: await hashPassword(password) },
  });
  if (created && role === 'owner') {
    await Pet.bulkCreate([
      { ownerId: user.id, name: 'Барсик', species: 'Кіт', breed: 'Метис' },
      { ownerId: user.id, name: 'Луна', species: 'Собака', breed: 'Коргі' },
    ]);
  }
}

const bulk = Number(process.argv[process.argv.indexOf('--bulk') + 1] ?? 0);
if (process.argv.includes('--bulk') && bulk > 0) {
  const hash = await hashPassword('bench-user-password');
  await db.query(`INSERT INTO users (email, password_hash, role, created_at, updated_at)
    SELECT 'owner' || g || '@bench.local', :hash, 'owner', now(), now()
    FROM generate_series(1, :bulk) g ON CONFLICT (email) DO NOTHING`, { replacements: { hash, bulk } });
  await db.query(`INSERT INTO pets (owner_id, name, species, created_at, updated_at)
    SELECT u.id, 'Pet ' || p, (ARRAY['Кіт', 'Собака', 'Папуга'])[1 + p % 3],
           now() - make_interval(mins => p + u.id % 1000), now()
    FROM users u CROSS JOIN generate_series(1, :per) p WHERE u.email LIKE '%@bench.local'`,
  { replacements: { per: PETS_PER_OWNER } });
  await db.query('ANALYZE users; ANALYZE pets');
}
const [[counts]] = await db.query('SELECT (SELECT count(*) FROM users) AS users, (SELECT count(*) FROM pets) AS pets');
process.stdout.write(`seed: users=${counts.users} pets=${counts.pets}\n`);
await db.close();
