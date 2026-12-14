/// Feature Flags клієнта (ПЗ № 17). Значення задаються під час збірки, без зміни коду:
/// `flutter build web --dart-define=ENABLE_NEW_UI=true`.
/// Серверні прапорці з тими самими назвами повертає `GET /api/v1/features`.
abstract final class FeatureFlags {
  /// Новий інтерфейс із візуальною ієрархією та українською локалізацією (ПЗ № 19).
  static const newUi = bool.fromEnvironment('ENABLE_NEW_UI');

  /// Онлайн-запис до лікаря (VC-06); до релізу v1.2.0 вимкнено.
  static const appointments = bool.fromEnvironment('ENABLE_APPOINTMENTS');
}
