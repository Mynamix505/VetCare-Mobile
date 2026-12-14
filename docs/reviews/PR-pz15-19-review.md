# Cross-Review: гілка `pz15-19-review` → `main`

Рев’ю змін ПЗ № 15–19 (коміти `0fd53b6` – `ac63a49`), 14.12.2026.
Фокус: **Рівень 2 – Архітектура**, **Рівень 3 – Безпека**. Стиль (Рівень 1) перевіряє ESLint / `flutter analyze`.

## Коментарі рев’ю

| № | Рівень | Файл | Коментар | Рішення |
|---|---|---|---|---|
| RC-1 | 2 – Архітектура | `src/server.js` | `main()` поєднує створення залежностей, запуск HTTP-сервера та обробку сигналів (41 рядок, 18 інструкцій – ESLint `max-lines-per-function`, `max-statements`). Пропоную виділити `createDependencies`, `listen`, `registerShutdown`. | Виправлено в `4e8be82` |
| RC-2 | 2 – Архітектура | `lib/app.dart`, `lib/core/config/feature_flags.dart` | Прапорець `ENABLE_NEW_UI` клієнта задається під час збірки, а сервер уже віддає прапорці через `GET /api/v1/features`. Два джерела правди – ризик розбіжності. Клієнт має читати прапорці з API під час запуску. | Technical Debt TD-03 |
| RC-3 | 2 – Архітектура | `lib/presentation/state/pets_notifier.dart` | `addLocal()` зберігає тварину лише в пам’яті; у режимі API дані зникнуть після перезапуску. Потрібен `POST /api/v1/pets` і метод репозиторію `createPet`. | Technical Debt TD-05 (VC-15) |
| RC-4 | 3 – Безпека | `compose.yaml` | Пароль PostgreSQL `vetcare_local` зберігається в репозиторії. Перенести в `.env` і зробити змінну обов’язковою (`${POSTGRES_PASSWORD:?}`), у `.env.example` – лише шаблон. | Виправлено в `4e8be82` |
| RC-5 | 3 – Безпека | `package-lock.json` | `npm audit`: `uuid@8.3.2` (транзитивно через `sequelize`) – GHSA-w5hq-g745-h8pq / CVE-2026-41907, moderate. `npm audit fix --force` понижує sequelize до 3.30.0 – неприйнятно. Використати `overrides` з `uuid ^11.1.1` і перевірити генерацію UUID. | Виправлено в `862dcb5` |
| RC-6 | 3 – Безпека | `src/middlewares/errorHandler.js` | Стек помилки в журналі корисний для діагностики, але в production може містити шляхи й фрагменти SQL. Логувати `errorName` завжди, `stack` – лише коли `NODE_ENV !== 'production'`. | Виправлено в `4e8be82` |
| RC-7 | 3 – Безпека | `lib/core/network/api_client.dart` | Release-збірка приймає `http://` у `API_BASE_URL` – трафік із медичними даними може піти без TLS (OWASP MASVS-NETWORK-1). | Виправлено в `ac63a49` |

## Technical Debt (неможливо виправити за 5 хвилин)

| ID | Мітка | Опис | Пов’язана вимога |
|---|---|---|---|
| TD-01 | `Technical Debt` | Міграція з `package:flutter/material.dart` на `package:material_ui` (14 info `deprecated_member_use` після Flutter 3.47) | – |
| TD-02 | `Technical Debt` | Єдиний ORM: перехід із Sequelize на Prisma, після чого override `uuid` стане непотрібним | VC-08 |
| TD-03 | `Technical Debt` | Клієнт читає Feature Flags із `GET /api/v1/features` замість `--dart-define` | – |
| TD-04 | `Technical Debt` | Рядки інтерфейсу в ARB-файли (`flutter gen-l10n`) замість класу `UkStrings` | CR-08 |
| TD-05 | `Technical Debt` | Серверне збереження тварин: `POST /api/v1/pets`, `ApiPetRepository.createPet` | VC-15 |
| TD-06 | `Technical Debt` → закрито | CI-конвеєр GitHub Actions: `eslint`, `npm test`, `npm audit`, `flutter analyze`, `flutter test`, `osv_pub_scan.py` – `.github/workflows/ci.yml` (`6d65b63`) | VC-07 |
| TD-07 | `Technical Debt` → закрито | Збірка Docker-образу, сканування Trivy (image, fs, config) і розгортання в production-режимі через Docker Compose в CI (`6d65b63`) | VC-07 |

## Перевірка в CI

Pull Request #1: усі 4 задачі GitHub Actions (Backend, Flutter, Docker, Android) пройдено. Скриншоти інтерфейсу «До / Після» знято на емуляторі Android 14 (Pixel 6, 1080 × 2400) інтеграційним тестом `integration_test/screenshots_test.dart`.
