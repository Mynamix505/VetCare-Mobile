import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/pet_model.dart';
import '../../data/repositories/pet_repository.dart';

enum PetsStatus { initial, loading, ready, failure }

class PetsNotifier extends ChangeNotifier {
  PetsNotifier(this._repository);

  final PetRepository _repository;
  PetsStatus _status = PetsStatus.initial;
  List<PetModel> _pets = const [];
  String? _error;
  bool _saving = false;
  bool _disposed = false;

  PetsStatus get status => _status;
  List<PetModel> get pets => _pets;
  String? get error => _error;

  /// true, поки запит збереження виконується: форма блокує кнопку (ПЗ № 22, UX-02).
  bool get saving => _saving;

  /// Очищення даних після виходу з облікового запису.
  void clear() {
    _pets = const [];
    _status = PetsStatus.initial;
    _error = null;
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (_disposed || _status == PetsStatus.loading) return;
    _status = PetsStatus.loading;
    _error = null;
    notifyListeners();
    try {
      final pets = await _repository.fetchPets();
      if (_disposed) return;
      _pets = List.unmodifiable(pets);
      _status = PetsStatus.ready;
    } catch (error) {
      if (_disposed) return;
      _status = PetsStatus.failure;
      _error = describeError(error);
    }
    notifyListeners();
  }

  /// Зберігає тварину. Повторний виклик під час збереження ігнорується, тому подвійне
  /// натискання «Зберегти» не створює дублікат (ПЗ № 22, UX-03).
  /// Повертає null у разі успіху або дружнє повідомлення про помилку.
  Future<String?> addPet(PetDraft draft) async {
    if (_disposed || _saving) return null;
    _saving = true;
    notifyListeners();
    try {
      final pet = await _repository.createPet(draft);
      if (_disposed) return null;
      _pets = List.unmodifiable([..._pets, pet]);
      _status = PetsStatus.ready;
      return null;
    } catch (error) {
      return describeError(error, saving: true);
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Повідомлення без технічних деталей і звинувачень користувача: що сталося
  /// і що зробити далі (ПЗ № 22, UX-05).
  static String describeError(Object error, {bool saving = false}) {
    final action = saving ? 'зберегти улюбленця' : 'завантажити список';
    return switch (error) {
      DioException(response: final response) when response?.statusCode == 401 =>
        'Щоб $action, увійдіть в обліковий запис.',
      // RBAC (реліз 2.0): сервер повернув 403 – роль не має доступу до розділу.
      DioException(response: final response) when response?.statusCode == 403 =>
        'Розділ «Мої улюбленці» доступний лише обліковому запису власника тварини.',
      DioException(type: DioExceptionType.connectionTimeout) ||
      DioException(type: DioExceptionType.receiveTimeout) ||
      DioException(type: DioExceptionType.connectionError) =>
        'Немає з’єднання з сервером. Перевірте інтернет і натисніть «Повторити».',
      FormatException() =>
        'Не вдалося $action: сервер оновлюється. Спробуйте за хвилину.',
      _ => 'Не вдалося $action. Спробуйте ще раз.',
    };
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
