import 'package:tcgmasterdex/widgets/pokemon_card.dart';

import '../database/database_helper.dart';
import '../models/inventory_card.dart';

class InventoryRepository {
  final DatabaseHelper _db = DatabaseHelper.instance;

  // Añadir carta al inventario
  Future<void> addCard({
    required PokemonCard card,
    double? purchasePrice,
    double? marketPrice, // <- NUEVO
    DateTime? purchaseDate,
    int quantity = 1,
    String? notes,
  }) async {
    final now = DateTime.now();
    final inventoryCard = InventoryCard(
      id: card.id,
      cardData: card,
      purchasePrice: purchasePrice,
      marketPrice: marketPrice, // <- NUEVO
      purchaseDate: purchaseDate,
      quantity: quantity,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );

    await _db.insertCard(inventoryCard.toMap());
  }

  // Obtener todas las cartas del inventario
  Future<List<InventoryCard>> getAllCards() async {
    final maps = await _db.getAllCards();
    return maps.map((map) => InventoryCard.fromMap(map)).toList();
  }

  // Obtener carta específica
  Future<InventoryCard?> getCard(String id) async {
    final map = await _db.getCard(id);
    return map != null ? InventoryCard.fromMap(map) : null;
  }

  // Verificar si una carta está en el inventario
  Future<bool> hasCard(String id) async {
    final card = await _db.getCard(id);
    return card != null;
  }

  // Actualizar carta
  Future<void> updateCard({
    required String id,
    double? purchasePrice,
    DateTime? purchaseDate,
    int? quantity,
    String? notes,
  }) async {
    final existing = await getCard(id);
    if (existing == null) return;

    final updatedMap = {
      ...existing.toMap(),
      if (purchasePrice != null) 'purchase_price': purchasePrice,
      if (purchaseDate != null) 'purchase_date': purchaseDate.toIso8601String(),
      if (quantity != null) 'quantity': quantity,
      if (notes != null) 'notes': notes,
      'updated_at': DateTime.now().toIso8601String(),
    };

    await _db.updateCard(id, updatedMap);
  }

  // Eliminar carta
  Future<void> deleteCard(String id) async {
    await _db.deleteCard(id);
  }

  // Incrementar cantidad
  Future<void> incrementQuantity(String id) async {
    final card = await getCard(id);
    if (card != null) {
      await updateCard(id: id, quantity: card.quantity + 1);
    }
  }

  // Decrementar cantidad
  Future<void> decrementQuantity(String id) async {
    final card = await getCard(id);
    if (card != null && card.quantity > 1) {
      await updateCard(id: id, quantity: card.quantity - 1);
    }
  }

  // Estadísticas
  Future<double> getTotalInvestment() async {
    return await _db.getTotalInvestment();
  }

  Future<int> getTotalCards() async {
    return await _db.getTotalCards();
  }

  Future<double> getTotalMarketValue() async {
    final cards = await getAllCards();
    double total = 0;
    for (var card in cards) {
      if (card.totalMarketValue != null) {
        total += card.totalMarketValue!;
      }
    }
    return total;
  }
}