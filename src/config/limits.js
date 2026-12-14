// Іменовані обмеження довжини полів і часу (замість «магічних чисел», ПЗ № 16).
export const LIMITS = Object.freeze({
  EMAIL: 254,
  PASSWORD_HASH: 200,
  PASSWORD_MIN: 8,
  PASSWORD_MAX: 128,
  PET_NAME: 60,
  PET_SPECIES: 40,
  PET_BREED: 60,
  JWT_SECRET_MIN: 32,
});
export const MS = Object.freeze({ MINUTE: 60_000, DAY: 86_400_000 });
export const LOGIN_WINDOW_MINUTES = 15;
