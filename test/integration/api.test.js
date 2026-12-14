import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../../src/app.js';
import { createLogger } from '../../src/config/logger.js';
import { hashPassword } from '../../src/utils/password.js';
import { createAuthService, createTokenService } from '../../src/services/authService.js';
import { createPetService } from '../../src/services/petService.js';
import { createLoginLimiter } from '../../src/middlewares/rateLimit.js';

// Інтеграційний рівень: HTTP + JWT + RBAC + ліміт входу; сховища даних – у пам’яті.
const logger = createLogger({ level: 'silent' });
const healthy = { checkDatabase: async () => {}, checkRedis: async () => 'PONG' };

async function start(t, limit = 5) {
  const users = [
    { id: 1, email: 'owner@vetcare.ua', role: 'owner', passwordHash: await hashPassword('owner-pass-1') },
    { id: 2, email: 'vet@vetcare.ua', role: 'vet', passwordHash: await hashPassword('vet-pass-12') },
    { id: 3, email: 'admin@vetcare.ua', role: 'admin', passwordHash: await hashPassword('admin-pass-1') },
  ];
  const pets = [];
  const userRepo = {
    findByEmail: async email => users.find(u => u.email === email) ?? null,
    listUsers: async () => users.map(({ id, email, role }) => ({ id, email, role })),
  };
  const petRepo = {
    listByOwner: async id => pets.filter(p => p.ownerId === id),
    create: async (ownerId, data) => {
      const pet = { id: pets.length + 1, ownerId, ...data };
      pets.push(pet);
      return pet;
    },
  };
  const tokens = createTokenService('integration-secret-integration-secret');
  const api = {
    users: userRepo, tokens, authService: createAuthService(userRepo, tokens),
    petService: createPetService(petRepo), limiter: createLoginLimiter({ limit, windowMs: 60_000 }),
  };
  const server = createApp({ healthRepository: healthy, logger, api }).listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  t.after(() => new Promise(resolve => { server.close(resolve); server.closeAllConnections(); }));
  const url = `http://127.0.0.1:${server.address().port}/api/v1`;
  const call = (path, { token, body, method = body ? 'POST' : 'GET' } = {}) => fetch(url + path, {
    method, headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: body && JSON.stringify(body),
  });
  const login = async (email, password) => (await (await call('/auth/login', { body: { email, password } })).json()).data;
  return { call, login };
}

test('owner logs in, creates and lists own pets', async t => {
  const { call, login } = await start(t);
  const { token, role } = await login('owner@vetcare.ua', 'owner-pass-1');
  assert.equal(role, 'owner');
  const created = await call('/pets', { token, body: { name: 'Рекс', species: 'Собака' } });
  assert.equal(created.status, 201);
  const list = await call('/pets', { token });
  assert.equal(list.status, 200);
  assert.deepEqual((await list.json()).data.map(p => p.name), ['Рекс']);
});

test('RBAC: 401 without token, 403 for wrong role, 200 for admin', async t => {
  const { call, login } = await start(t);
  assert.equal((await call('/pets')).status, 401);
  const vet = await login('vet@vetcare.ua', 'vet-pass-12');
  assert.equal((await call('/pets', { token: vet.token })).status, 403);
  const owner = await login('owner@vetcare.ua', 'owner-pass-1');
  assert.equal((await call('/admin/users', { token: owner.token })).status, 403);
  const admin = await login('admin@vetcare.ua', 'admin-pass-1');
  const users = await call('/admin/users', { token: admin.token });
  assert.equal(users.status, 200);
  assert.equal(JSON.stringify(await users.json()).includes('passwordHash'), false);
});

test('validation and wrong password return 400 / 401 without details', async t => {
  const { call } = await start(t);
  assert.equal((await call('/auth/login', { body: { email: 'not-an-email', password: '12345678' } })).status, 400);
  const wrong = await call('/auth/login', { body: { email: 'owner@vetcare.ua', password: 'bad-password' } });
  assert.equal(wrong.status, 401);
  assert.deepEqual(await wrong.json(), { error: { code: 'INVALID_CREDENTIALS', message: 'Invalid email or password' } });
});

test('rate limiter blocks brute force after N attempts with 429', async t => {
  const { call } = await start(t, 3);
  const statuses = [];
  for (let i = 0; i < 5; i += 1) {
    const r = await call('/auth/login', { body: { email: 'owner@vetcare.ua', password: `guess-${i}xx` } });
    statuses.push(r.status);
  }
  assert.deepEqual(statuses, [401, 401, 401, 429, 429]);
});
