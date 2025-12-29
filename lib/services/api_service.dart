import 'dart:async';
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
    int? pageSize,
  }) async {
    try {
      // Limpia y normaliza la query
      String cleanQuery = query.trim();

      // Reemplaza caracteres problemáticos
      cleanQuery = cleanQuery.replaceAll('.', '');

      final uri = Uri.parse('${ApiConstants.baseUrl}/cards').replace(queryParameters: {
        'q': 'name:"$cleanQuery"', // <- Cambia a búsqueda exacta entre comillas
        'page': page.toString(),
        'pageSize': (pageSize ?? ApiConstants.defaultPageSize).toString(),
      });

      final response = await http.get(
        uri,
        headers: _headers,
      ).timeout(ApiConstants.requestTimeout);

      if (response.statusCode == 200) {
        final result = json.decode(response.body);

        // Si no hay resultados con búsqueda exacta, intenta wildcard
        if (result['data'].isEmpty) {
          final wildcardUri = Uri.parse('${ApiConstants.baseUrl}/cards').replace(queryParameters: {
            'q': 'name:$cleanQuery*',
            'page': page.toString(),
            'pageSize': (pageSize ?? ApiConstants.defaultPageSize).toString(),
          });

          final wildcardResponse = await http.get(
            wildcardUri,
            headers: _headers,
          ).timeout(ApiConstants.requestTimeout);

          if (wildcardResponse.statusCode == 200) {
            return json.decode(wildcardResponse.body);
          }
        }

        return result;
      } else {
        throw Exception('Error ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  //Búsqueda de cartas
  Future<Map<String, dynamic>> smartSearch({
    required String query,
    int page = 1,
    int? pageSize,
    int maxRetries = 2,
  }) async {
    int attempt = 0;

    while (attempt < maxRetries) {
      try {
        String cleanQuery = query.trim().replaceAll('.', '');

        print('🔄 Intento ${attempt + 1}/$maxRetries');

        // Intenta primero búsqueda exacta (más rápida)
        final exactUri = Uri.parse('${ApiConstants.baseUrl}/cards').replace(queryParameters: {
          'q': 'name:"$cleanQuery"',
          'page': page.toString(),
          'pageSize': (pageSize ?? ApiConstants.defaultPageSize).toString(),
        });

        try {
          final exactResponse = await http.get(
            exactUri,
            headers: _headers,
          ).timeout(const Duration(seconds: 10));

          if (exactResponse.statusCode == 200) {
            final result = json.decode(exactResponse.body);
            if (result['data'].isNotEmpty) {
              print('✅ Búsqueda exacta exitosa');
              return result;
            }
          }
        } catch (_) {
          print('⚠️ Búsqueda exacta falló, intentando wildcard...');
        }

        // Si no hubo resultados, intenta wildcard
        final wildcardUri = Uri.parse('${ApiConstants.baseUrl}/cards').replace(queryParameters: {
          'q': 'name:$cleanQuery*',
          'page': page.toString(),
          'pageSize': (pageSize ?? ApiConstants.defaultPageSize).toString(),
        });

        final wildcardResponse = await http.get(
          wildcardUri,
          headers: _headers,
        ).timeout(const Duration(seconds: 15));

        if (wildcardResponse.statusCode == 200) {
          print('✅ Búsqueda wildcard exitosa');
          return json.decode(wildcardResponse.body);
        } else if (wildcardResponse.statusCode == 504) {
          throw TimeoutException('Gateway timeout');
        } else {
          throw Exception('Error ${wildcardResponse.statusCode}');
        }

      } on TimeoutException catch (e) {
        attempt++;
        if (attempt >= maxRetries) {
          throw Exception('La API de PokémonTCG no responde. Intenta de nuevo en unos minutos.');
        }
        print('⏱️ Timeout, reintentando...');
        await Future.delayed(Duration(seconds: 2 * attempt)); // Espera progresiva

      } catch (e) {
        throw Exception('Error de conexión: $e');
      }
    }

    throw Exception('No se pudo conectar después de $maxRetries intentos');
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