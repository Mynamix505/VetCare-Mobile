/// Рядки інтерфейсу українською (УТП «повна українська локалізація»).
/// Перенесення в ARB-файли flutter_localizations залишається в бэклозі як TD-04.
abstract final class UkStrings {
  static const appTitle = 'VetCare';
  static const petsTitle = 'Мої улюбленці';
  static const petsSubtitle =
      'Медична картка, щеплення та записи до лікаря – в одному місці.';
  static const demoBanner = 'Демо-режим: показано вигаданих тварин';
  static const addPet = 'Додати улюбленця';
  static const emptyList =
      'Улюбленців поки немає. Додайте першого, щоб вести його медичну картку.';
  static const retry = 'Повторити';
  static const save = 'Зберегти';
  static const cancel = 'Скасувати';
  static const name = 'Кличка';
  static const species = 'Вид';
  static const breed = 'Порода';
  static const breedUnknown = 'Не вказано';
  static const nameRequired = 'Вкажіть кличку';
  static const speciesRequired = 'Вкажіть вид';
  static const petSaved = 'Улюбленця збережено';
  static const saving = 'Зберігаємо…';
  static const medicalCard = 'Медична картка';
  static const medicalEmpty =
      'Історія оглядів і щеплень з’явиться після першого візиту до лікаря.';
  static const book = 'Записатися на прийом';
  static const bookSoon = 'Онлайн-запис стане доступним у релізі v1.2.0';
  static const demoCard = 'Демонстраційна картка';
  static const themeDark = 'Увімкнути темну тему';
  static const themeLight = 'Увімкнути світлу тему';
  static const yourPets = 'ВАШІ УЛЮБЛЕНЦІ';
  static const petsCount = 'Улюбленців';
  static const nextVisit = 'Наступний візит';
  static const noVisits = 'Не заплановано';
  static const profile = 'Профіль';
  static const loginTitle = 'Вхід';
  static const loginSubtitle =
      'Увійдіть, щоб бачити медичні картки своїх улюбленців.';
  static const email = 'Email';
  static const password = 'Пароль';
  static const login = 'Увійти';
  static const loggingIn = 'Входимо…';
  static const logout = 'Вийти';
  static const showPassword = 'Показати пароль';
  static const hidePassword = 'Сховати пароль';
  static const emailInvalid = 'Вкажіть email у форматі name@example.com';
  static const passwordShort = 'Пароль – щонайменше 8 символів';
  static const loginWrong = 'Невірний email або пароль.';
  static const loginTooMany =
      'Забагато спроб входу. З міркувань безпеки вхід тимчасово заблоковано – спробуйте через 15 хвилин.';
  static const loginOffline =
      'Немає з’єднання з сервером. Перевірте інтернет і спробуйте ще раз.';
  static const loginFailed = 'Не вдалося увійти. Спробуйте ще раз.';
}
