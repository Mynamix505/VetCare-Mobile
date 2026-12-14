import 'package:dio/dio.dart';

import '../../core/constants/api_endpoints.dart';
import '../models/pet_model.dart';

abstract interface class PetRepository {
  Future<List<PetModel>> fetchPets();

  /// Створює тварину і повертає її з ідентифікатором сервера (VC-15).
  Future<PetModel> createPet(PetDraft draft);
}

/// Дані форми «Додати улюбленця» до збереження.
class PetDraft {
  const PetDraft({required this.name, required this.species, this.breed});

  final String name;
  final String species;
  final String? breed;

  Map<String, Object?> toJson() =>
      {'name': name, 'species': species, if (breed != null) 'breed': breed};
}

class ApiPetRepository implements PetRepository {
  ApiPetRepository(this._client);

  final Dio _client;

  @override
  Future<List<PetModel>> fetchPets() async {
    final response = await _client.get<Object?>(ApiEndpoints.pets);
    final body = response.data;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Expected a data array.');
    }
    return (body['data'] as List).map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Expected a pet object.');
      }
      return PetModel.fromJson(item);
    }).toList(growable: false);
  }

  @override
  Future<PetModel> createPet(PetDraft draft) async {
    final response =
        await _client.post<Object?>(ApiEndpoints.pets, data: draft.toJson());
    final body = response.data;
    if (body is! Map<String, dynamic> ||
        body['data'] is! Map<String, dynamic>) {
      throw const FormatException('Expected a pet object.');
    }
    return PetModel.fromJson(body['data'] as Map<String, dynamic>);
  }
}

class DemoPetRepository implements PetRepository {
  DemoPetRepository(
      {this.ukrainian = false,
      this.saveLatency = const Duration(milliseconds: 800)});

  final bool ukrainian;

  /// Імітація мережевої затримки збереження: на ній видно блокування кнопки (ПЗ № 22).
  final Duration saveLatency;
  int _created = 0;

  @override
  Future<PetModel> createPet(PetDraft draft) async {
    await Future<void>.delayed(saveLatency);
    _created++;
    return PetModel(
        id: 'demo-new-$_created',
        name: draft.name,
        species: draft.species,
        breed: draft.breed);
  }

  @override
  Future<List<PetModel>> fetchPets() async => ukrainian
      ? const [
          PetModel(
              id: 'demo-1', name: 'Барсик', species: 'Кіт', breed: 'Метис'),
          PetModel(
              id: 'demo-2', name: 'Луна', species: 'Собака', breed: 'Коргі'),
        ]
      : const [
          PetModel(
              id: 'demo-1', name: 'Барсик', species: 'Кот', breed: 'Метис'),
          PetModel(
              id: 'demo-2', name: 'Луна', species: 'Собака', breed: 'Корги'),
        ];
}
