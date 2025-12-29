class PokemonCard {
  final String id;
  final String name;
  final String? supertype;
  final List<String>? subtypes;
  final String? hp;
  final List<String>? types;
  final String? rarity;
  final String? artist;
  final String setId;
  final String setName;
  final String number;
  final Map<String, dynamic>? images;
  final Map<String, dynamic>? cardmarket;
  final Map<String, dynamic>? tcgplayer;

  PokemonCard({
    required this.id,
    required this.name,
    this.supertype,
    this.subtypes,
    this.hp,
    this.types,
    this.rarity,
    this.artist,
    required this.setId,
    required this.setName,
    required this.number,
    this.images,
    this.cardmarket,
    this.tcgplayer,
  });

  factory PokemonCard.fromJson(Map<String, dynamic> json) {
    return PokemonCard(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      supertype: json['supertype'],
      subtypes: json['subtypes'] != null
          ? List<String>.from(json['subtypes'])
          : null,
      hp: json['hp'],
      types: json['types'] != null
          ? List<String>.from(json['types'])
          : null,
      rarity: json['rarity'],
      artist: json['artist'],
      setId: json['set']?['id'] ?? '',
      setName: json['set']?['name'] ?? '',
      number: json['number'] ?? '',
      images: json['images'],
      cardmarket: json['cardmarket'],
      tcgplayer: json['tcgplayer'],
    );
  }

  // URL de imagen (alta resolución)
  String get imageUrl => images?['large'] ?? images?['small'] ?? '';

  // Precio de mercado (Cardmarket para Europa)
  double? get marketPrice {
    return cardmarket?['prices']?['averageSellPrice']?.toDouble();
  }

  // Precio TCGPlayer (alternativo)
  double? get tcgPlayerPrice {
    return tcgplayer?['prices']?['holofoil']?['market']?.toDouble() ??
        tcgplayer?['prices']?['normal']?['market']?.toDouble();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'supertype': supertype,
      'subtypes': subtypes,
      'hp': hp,
      'types': types,
      'rarity': rarity,
      'artist': artist,
      'setId': setId,
      'setName': setName,
      'number': number,
      'images': images,
      'cardmarket': cardmarket,
      'tcgplayer': tcgplayer,
    };
  }
}