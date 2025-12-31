import 'dart:convert';
import 'package:http/http.dart' as http;
import 'tcgdex_adapter.dart';

class TCGDexService {
  static const String _baseUrl = 'https://api.tcgdex.net/v2/en';

  List<Map<String, dynamic>>? _cachedCards;

  Future<List<Map<String, dynamic>>> _getAllCards() async {
    if (_cachedCards != null) return _cachedCards!;

    try {
      print('📥 Descargando catálogo de cartas...');
      final response = await http.get(
        Uri.parse('$_baseUrl/cards'),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List<dynamic> cardList = json.decode(response.body);
        _cachedCards = cardList.cast<Map<String, dynamic>>();
        print('✅ ${_cachedCards!.length} cartas en caché');
        return _cachedCards!;
      } else {
        throw Exception('Error ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error descargando catálogo: $e');
    }
  }

  Future<Map<String, dynamic>> searchCards({
    required String query,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final allCards = await _getAllCards();

      print('🔍 Buscando "$query" en ${allCards.length} cartas');

      final searchLower = query.toLowerCase();
      final filtered = allCards.where((card) {
        final name = card['name']?.toString().toLowerCase() ?? '';
        final hasImage = card['image']?.toString().isNotEmpty ?? false;

        // Solo incluir cartas que coincidan Y tengan imagen
        return name.contains(searchLower) && hasImage;
      }).toList();

      print('📊 ${filtered.length} cartas encontradas (con imagen)');

      final startIndex = (page - 1) * pageSize;
      final endIndex = startIndex + pageSize;
      final paginatedCards = filtered.sublist(
        startIndex,
        endIndex > filtered.length ? filtered.length : endIndex,
      );

      print('📄 Mostrando ${paginatedCards.length} cartas');

      final adaptedCards = paginatedCards
          .map((card) => TCGDexAdapter.toPokemonTCGFormat(card))
          .toList();

      print('✅ ${adaptedCards.length} cartas procesadas');

      return {
        'data': adaptedCards,
        'totalCount': filtered.length,
        'page': page,
        'pageSize': pageSize,
      };
    } catch (e) {
      print('❌ Error en búsqueda: $e');
      throw Exception('Error en búsqueda: $e');
    }
  }

  // Obtener detalles completos de una carta específica
  Future<Map<String, dynamic>?> getCardDetails(String cardId) async {
    try {
      if (cardId.isEmpty) return null;

      final parts = cardId.split('-');
      if (parts.length < 2) return null;

      final setId = parts[0];
      final number = parts.sublist(1).join('-');

      final url = 'https://api.tcgdex.net/v2/en/cards/$setId/$number';
      print('🔍 Obteniendo detalles de: $url');

      final response = await http.get(
        Uri.parse(url),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        print('✅ Detalles obtenidos para $cardId');
        return json.decode(response.body);
      } else {
        print('⚠️ Detalles no disponibles para $cardId');
        return null;
      }
    } catch (e) {
      print('⚠️ Error obteniendo detalles de $cardId: $e');
      return null;
    }
  }

  void clearCache() {
    _cachedCards = null;
  }
}