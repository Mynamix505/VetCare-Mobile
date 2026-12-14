import { test } from 'node:test';
import assert from 'node:assert/strict';
import { hashPassword, verifyPassword } from '../../src/utils/password.js';
import { createAuthService, createTokenService } from '../../src/services/authService.js';
import { authenticate, requireRole } from '../../src/middlewares/auth.js';

const SECRET = 'unit-test-secret-unit-test-secret-1234';
const res = () => ({
  statusCode: 200, body: undefined,
  status(code) { this.statusCode = code; return this; },
  json(body) { this.body = body; return this; },
});

test('passwords are stored as salted scrypt hashes and verified in constant time', async () => {
  const a = await hashPassword('correct horse');
  const b = await hashPassword('correct horse');
  assert.match(a, /^scrypt\$[0-9a-f]{32}\$[0-9a-f]{128}$/);
  assert.notEqual(a, b);
  assert.equal(await verifyPassword('correct horse', a), true);
  assert.equal(await verifyPassword('wrong', a), false);
  assert.equal(await verifyPassword('x', 'plain-text'), false);
});

test('JWT carries user id and role; tampered or foreign tokens are rejected', async () => {
  const tokens = createTokenService(SECRET, '5m');
  const token = await tokens.sign({ id: 7, role: 'vet' });
  assert.deepEqual(await tokens.verify(token), { id: 7, role: 'vet' });
  const other = createTokenService('another-secret-another-secret-12345');
  await assert.rejects(other.verify(token));
  await assert.rejects(tokens.verify(`${token.slice(0, -2)}xx`));
});

test('expired JWT is rejected', async () => {
  const tokens = createTokenService(SECRET, '1s');
  const token = await tokens.sign({ id: 1, role: 'owner' });
  await new Promise(resolve => setTimeout(resolve, 2100));
  await assert.rejects(tokens.verify(token), /exp/);
});

test('login returns a token only for valid credentials', async () => {
  const user = { id: 3, email: 'owner@vetcare.ua', role: 'owner', passwordHash: await hashPassword('owner-pass-1') };
  const users = { findByEmail: async email => (email === user.email ? user : null) };
  const auth = createAuthService(users, createTokenService(SECRET));
  const session = await auth.login('Owner@VetCare.ua', 'owner-pass-1');
  assert.equal(session.role, 'owner');
  assert.ok(session.token.split('.').length === 3);
  assert.equal(await auth.login('owner@vetcare.ua', 'wrong-pass'), null);
  assert.equal(await auth.login('nobody@vetcare.ua', 'owner-pass-1'), null);
});

test('authenticate rejects missing and invalid bearer tokens with 401', async () => {
  const mw = authenticate(createTokenService(SECRET));
  const missing = res(); await mw({ get: () => undefined }, missing, () => {});
  const invalid = res(); await mw({ get: () => 'Bearer abc.def.ghi' }, invalid, () => {});
  assert.deepEqual([missing.statusCode, invalid.statusCode], [401, 401]);
  const token = await createTokenService(SECRET).sign({ id: 5, role: 'owner' });
  const req = { get: () => `Bearer ${token}` };
  let passed = false;
  await mw(req, res(), () => { passed = true; });
  assert.ok(passed);
  assert.deepEqual(req.user, { id: 5, role: 'owner' });
});

test('requireRole allows listed roles and audits denials with 403', () => {
  const audit = [];
  const mw = requireRole(['admin'], { warn: data => audit.push(data) });
  let passed = false;
  mw({ user: { role: 'admin' }, originalUrl: '/x' }, res(), () => { passed = true; });
  const denied = res();
  mw({ user: { id: 2, role: 'owner' }, originalUrl: '/api/v1/admin/users?x=1' }, denied, () => {});
  assert.ok(passed);
  assert.equal(denied.statusCode, 403);
  assert.deepEqual([audit[0].event, audit[0].route, audit[0].role], ['rbac_denied', '/api/v1/admin/users', 'owner']);
});
