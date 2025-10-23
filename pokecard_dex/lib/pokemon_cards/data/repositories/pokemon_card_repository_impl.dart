import 'package:dio/dio.dart';
import 'package:pokecard_dex/pokemon_cards/data/models/pokemon_card_model.dart';
import 'package:pokecard_dex/pokemon_cards/domain/entities/pokemon_card.dart';
import 'package:pokecard_dex/pokemon_cards/domain/repositories/pokemon_card_repository.dart';

class PokemonCardRepositoryImpl implements PokemonCardRepository {
  PokemonCardRepositoryImpl({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 20),
                baseUrl: _baseUrl,
              ),
            );

  final Dio _dio;
  static const _baseUrl = 'https://api.pokemontcg.io/v2';

  @override
  Future<List<PokemonCard>> getCards({
    required int page,
    int pageSize = 20,
    String? nameQuery,
    List<String>? types,
  }) async {
    try {
      final q = _buildQuery(nameQuery: nameQuery, types: types);
      final response = await _dio.get<Map<String, dynamic>>(
        '/cards',
        queryParameters: <String, dynamic>{
          'page': page,
          'pageSize': pageSize,
          'orderBy': 'name',
          if (q != null && q.isNotEmpty) 'q': q,
        },
      );

      final data = response.data;
      if (response.statusCode == 200 && data != null && data['data'] is List) {
        final results = data['data'] as List<dynamic>;
        return results
            .map((e) => PokemonCardModel.fromJson(e as Map<String, dynamic>))
            .map((m) => m.toEntity())
            .toList();
      }
      throw Exception('Respuesta inválida al cargar cartas');
    } on DioException catch (e) {
      throw Exception('Error de red al cargar cartas: ${e.message}');
    }
  }

  @override
  Future<PokemonCard> getCardById(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/cards/$id');
      final data = response.data;
      if (response.statusCode == 200 && data != null && data['data'] is Map) {
        final json = data['data'] as Map<String, dynamic>;
        return PokemonCardModel.fromJson(json).toEntity();
      }
      throw Exception('Carta no encontrada');
    } on DioException catch (e) {
      throw Exception('Error de red en detalle: ${e.message}');
    }
  }

  String? _buildQuery({String? nameQuery, List<String>? types}) {
    final parts = <String>[];

    if (nameQuery != null && nameQuery.trim().isNotEmpty) {
      final q = nameQuery.trim();
      parts.add('name:$q*');
    }

    if (types != null && types.isNotEmpty) {
      final ors = types.map((t) => t.toLowerCase()).join(' OR ');
      parts.add('types:($ors)');
    }

    if (parts.isEmpty) return null;
    return parts.join(' ');
  }
}
