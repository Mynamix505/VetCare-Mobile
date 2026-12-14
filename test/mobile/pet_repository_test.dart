import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vetcare_mobile/data/repositories/pet_repository.dart';
import 'package:vetcare_mobile/presentation/state/pets_notifier.dart';

DioException _dio(DioExceptionType type, [int? status]) => DioException(
      requestOptions: RequestOptions(path: '/api/v1/pets'),
      type: type,
      response: status == null
          ? null
          : Response(
              requestOptions: RequestOptions(path: '/api/v1/pets'),
              statusCode: status),
    );

void main() {
  test('PetDraft omits an empty breed in the request body', () {
    expect(const PetDraft(name: 'Рекс', species: 'Собака').toJson(),
        {'name': 'Рекс', 'species': 'Собака'});
    expect(
        const PetDraft(name: 'Мурка', species: 'Кіт', breed: 'Британська')
            .toJson(),
        containsPair('breed', 'Британська'));
  });

  test('demo repository assigns unique ids after the simulated delay',
      () async {
    final repository = DemoPetRepository(saveLatency: Duration.zero);
    final first =
        await repository.createPet(const PetDraft(name: 'А', species: 'Кіт'));
    final second =
        await repository.createPet(const PetDraft(name: 'Б', species: 'Кіт'));
    expect(first.id, isNot(second.id));
    expect(second.name, 'Б');
  });

  test('error text for 401 asks to sign in instead of blaming the user', () {
    expect(PetsNotifier.describeError(_dio(DioExceptionType.badResponse, 401)),
        'Щоб завантажити список, увійдіть в обліковий запис.');
  });

  test('network errors explain the cause and the next step', () {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.connectionError,
    ]) {
      expect(PetsNotifier.describeError(_dio(type), saving: true),
          contains('Перевірте інтернет'));
    }
  });

  test('unexpected server format does not leak technical details', () {
    final text = PetsNotifier.describeError(
        const FormatException('Expected a data array.'));
    expect(text, isNot(contains('Expected')));
    expect(text, contains('Спробуйте за хвилину'));
  });
}
