import 'dart:convert';

class TCGDexAdapter {
  static Map<String, dynamic> toPokemonTCGFormat(Map<String, dynamic> tcgdexCard) {
    // Construir URL de imagen
    String imageUrl = tcgdexCard['image']?.toString() ?? '';

    if (imageUrl.isNotEmpty && !imageUrl.startsWith('http')) {
      imageUrl = 'https://assets.tcgdex.net$imageUrl';
    }

    if (imageUrl.isNotEmpty && !imageUrl.endsWith('.webp') && !imageUrl.endsWith('.png')) {
      imageUrl = '$imageUrl/high.webp';
    }

    final String smallImageUrl = imageUrl.replaceAll('/high.webp', '/low.webp');

    // Extraer set del ID (ej: "det1-10" -> set: "det1")
    final cardId = tcgdexCard['id']?.toString() ?? '';
    final setId = cardId.split('-').first;

    return {
      'id': cardId,
      'name': tcgdexCard['name'] ?? 'Unknown',
      'supertype': 'Pokémon',
      'subtypes': [],
      'hp': null,
      'types': [],
      'rarity': null,
      'artist': null,
      'set': {
        'id': setId,
        'name': 'Unknown Set',
      },
      'number': tcgdexCard['localId']?.toString() ?? '1',
      'images': {
        'small': smallImageUrl,
        'large': imageUrl,
      },
      'cardmarket': {
        'prices': {
          'averageSellPrice': 0.0,
        }
      },
      'tcgplayer': null,
    };
  }
}