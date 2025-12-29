import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/constants.dart';

class PokemonTCGService {
  static const String _baseUrl = 'https://api.pokemontcg.io/v2';
  static const String _apiKey = 'e59277fd-63e2-438f-9f52-c8e80090ce2c';

  // Headers con API key
  Map<String, String> get _headers => {
    'X-Api-Key': _apiKey,
  };

  // Buscar cartas
  Future<Map<String, dynamic>> searchCards({
    required String query,
    int page = 1,
    int? pageSize = ApiConstants.defaultPageSize,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/cards').replace(queryParameters: {
        'q': 'name:$query*',
        'page': page.toString(),
        'pageSize': (pageSize ?? ApiConstants.defaultPageSize).toString(),
      });

      final response = await http.get(
        uri,
        headers: _headers,
      ).timeout(ApiConstants.requestTimeout);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Obtener carta específica por ID
  Future<Map<String, dynamic>> getCard(String id) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/cards/$id'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Buscar por set específico
  Future<Map<String, dynamic>> searchBySet({
    required String setId,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/cards').replace(queryParameters: {
        'q': 'set.id:$setId',
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      });

      final response = await http.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Búsqueda avanzada (puedes personalizar los filtros)
  Future<Map<String, dynamic>> advancedSearch({
    String? name,
    String? supertype,
    String? subtype,
    String? rarity,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      List<String> queries = [];

      if (name != null && name.isNotEmpty) {
        queries.add('name:$name*');
      }
      if (supertype != null) {
        queries.add('supertype:$supertype');
      }
      if (subtype != null) {
        queries.add('subtypes:$subtype');
      }
      if (rarity != null) {
        queries.add('rarity:$rarity');
      }

      final uri = Uri.parse('$_baseUrl/cards').replace(queryParameters: {
        'q': queries.join(' '),
        'page': page.toString(),
        'pageSize': pageSize.toString(),
      });

      final response = await http.get(uri, headers: _headers);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }
}