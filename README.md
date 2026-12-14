# VetCare Mobile

Мобільний застосунок для ветеринарної клініки: клієнт на Flutter і серверна частина на Node.js / Express.
План розвитку – [PLAN.md](PLAN.md), backend-специфікація – [docs/backend-plan.md](docs/backend-plan.md),
інструкції для мобільного клієнта – [docs/mobile.md](docs/mobile.md).

## Вимоги до середовища (зафіксовані версії)

| Компонент | Версія | Де зафіксовано |
|---|---|---|
| Node.js | 24.x | `.nvmrc`, `package.json` → `engines`, `.npmrc` → `engine-strict=true` |
| npm | 11+ | `package.json` → `engines` |
| Залежності npm | точні версії | `package-lock.json` (встановлювати лише `npm ci`) |
| Flutter / Dart | 3.50.3 / ≥ 3.6 | `pubspec.yaml` → `environment`, `FLUTTER_VERSION` у CI |
| Залежності Pub | точні версії | `pubspec.lock` |
| PostgreSQL / Redis | 17 / 7 | `compose.yaml` |
| Docker-образ API | `node:24.24-alpine3.25` | `Dockerfile` |

На Node.js іншої мажорної версії `npm ci` завершиться помилкою `EBADENGINE` – це навмисно.

## Запуск за 4 команди (Docker)

```bash
git clone https://github.com/Mynamix505/VetCare-Mobile.git && cd VetCare-Mobile
cp .env.example .env            # змініть POSTGRES_PASSWORD
docker compose --profile app up -d --build --wait
curl http://localhost:3000/api/v1/health/ready   # {"status":"ok",...}
```

## Локальна розробка без Docker-образу API

```bash
nvm use                          # Node.js 24 з .nvmrc
npm ci                           # точні версії з package-lock.json
cp .env.example .env
docker compose up -d --wait      # лише PostgreSQL і Redis
npm run dev
```

У PowerShell використовуйте `npm.cmd` і `Copy-Item .env.example .env`.

## Тести (піраміда тестування)

| Рівень | Команда | Що перевіряє |
|---|---|---|
| Unit | `npm run test:unit` | функції та middleware ізольовано |
| Integration | `npm run test:integration` | HTTP-сервер з маршрутами; з `INTEGRATION_DATABASE_URL` і `INTEGRATION_REDIS_URL` – справжні PostgreSQL і Redis |
| E2E | `E2E_BASE_URL=http://localhost:3000 npm run test:e2e` | розгорнутий стек |
| Покриття | `npm run test:coverage` | поріг 90 % рядків |
| Flutter | `flutter test test/mobile` | моделі, стан, віджети |
| Flutter E2E | `flutter drive --driver=test_driver/integration_test.dart --target=integration_test/screenshots_test.dart` | застосунок на емуляторі Android |

Навантажувальне і стрес-тестування (k6): `bash scripts/perf_test.sh` (потрібні Docker і k6).

## Журнали

API пише структуровані JSON-журнали (pino) у stdout: рівні `DEBUG`, `INFO`, `WARN`, `ERROR`, `FATAL`.
Рівень задається змінною `LOG_LEVEL`. Паролі, рядки підключення та заголовки авторизації маскуються.

## Доступні endpoints

| Метод | Шлях | Результат |
|---|---|---|
| GET | `/api/v1/health` | 200, процес обробляє HTTP |
| GET | `/api/v1/health/ready` | 200, якщо PostgreSQL і Redis доступні; інакше 503 |
| GET | `/api/v1/features` | стан Feature Flags |

## CI

GitHub Actions (`.github/workflows/ci.yml`): ESLint і тести, переносимість на Ubuntu / Windows / macOS,
встановлення в чистому контейнері, Docker-образ із Trivy, розгортання з E2E і ZAP, k6, Android-емулятор.
