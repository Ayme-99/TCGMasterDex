import 'dart:convert';

import 'package:tcgmasterdex/widgets/pokemon_card.dart';

class InventoryCard {
  final String id;
  final PokemonCard cardData;
  final double? purchasePrice;
  final double? marketPrice; // <- NUEVO: Precio de mercado guardado
  final DateTime? purchaseDate;
  final int quantity;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  InventoryCard({
    required this.id,
    required this.cardData,
    this.purchasePrice,
    this.marketPrice, // <- NUEVO
    this.purchaseDate,
    this.quantity = 1,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': cardData.name,
      'set_id': cardData.setId,
      'set_name': cardData.setName,
      'number': cardData.number,
      'rarity': cardData.rarity,
      'image_url': cardData.imageUrl,
      'purchase_price': purchasePrice,
      'market_price': marketPrice, // <- NUEVO
      'purchase_date': purchaseDate?.toIso8601String(),
      'quantity': quantity,
      'notes': notes,
      'card_data': json.encode(cardData.toJson()),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory InventoryCard.fromMap(Map<String, dynamic> map) {
    return InventoryCard(
      id: map['id'],
      cardData: PokemonCard.fromJson(json.decode(map['card_data'])),
      purchasePrice: map['purchase_price']?.toDouble(),
      marketPrice: map['market_price']?.toDouble(), // <- NUEVO
      purchaseDate: map['purchase_date'] != null
          ? DateTime.parse(map['purchase_date'])
          : null,
      quantity: map['quantity'] ?? 1,
      notes: map['notes'],
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }

  // Calcular valor de mercado total (usar el precio guardado)
  double? get totalMarketValue {
    return marketPrice != null ? marketPrice! * quantity : null;
  }

  // Calcular inversión total
  double? get totalInvestment {
    return purchasePrice != null ? purchasePrice! * quantity : null;
  }

  // Calcular ganancia/pérdida
  double? get profitLoss {
    if (totalMarketValue != null && totalInvestment != null) {
      return totalMarketValue! - totalInvestment!;
    }
    return null;
  }
}