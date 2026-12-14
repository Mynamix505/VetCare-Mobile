import { SignJWT, jwtVerify } from 'jose';
import { verifyPassword } from '../utils/password.js';

const ISSUER = 'vetcare-api';
const ALGORITHM = 'HS256';
// Хеш-заглушка для неіснуючого email: перевірка триває стільки ж, скільки для справжнього
// користувача, тому за часом відповіді не можна дізнатися, чи зареєстрована адреса.
const SALT_HEX = 32;
const HASH_HEX = 128;
const DUMMY_HASH = `scrypt$${'0'.repeat(SALT_HEX)}$${'0'.repeat(HASH_HEX)}`;

export function createTokenService(secret, ttl = '15m') {
  const key = new TextEncoder().encode(secret);
  return {
    sign: user => new SignJWT({ role: user.role })
      .setProtectedHeader({ alg: ALGORITHM }).setSubject(String(user.id))
      .setIssuer(ISSUER).setIssuedAt().setExpirationTime(ttl).sign(key),
    async verify(token) {
      const { payload } = await jwtVerify(token, key, { issuer: ISSUER, algorithms: [ALGORITHM] });
      return { id: Number(payload.sub), role: payload.role };
    },
  };
}

export function createAuthService(users, tokens) {
  return {
    async login(email, password) {
      const user = await users.findByEmail(email.toLowerCase());
      const valid = await verifyPassword(password, user?.passwordHash ?? DUMMY_HASH);
      if (!user || !valid) return null;
      return { token: await tokens.sign(user), role: user.role };
    },
  };
}
