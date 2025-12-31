import 'package:flutter/foundation.dart';
import 'package:tcgmasterdex/widgets/pokemon_card.dart';
import '../models/inventory_card.dart';
import '../repositories/inventory_repository.dart';

class InventoryProvider extends ChangeNotifier {
  final InventoryRepository _repository = InventoryRepository();

  List<InventoryCard> _cards = [];
  bool _isLoading = false;
  String? _error;

  List<InventoryCard> get cards => _cards;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get totalCards => _cards.fold(0, (sum, card) => sum + card.quantity);

  // Cargar todas las cartas
  Future<void> loadCards() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _cards = await _repository.getAllCards();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Verificar si carta está en inventario
  Future<bool> hasCard(String id) async {
    return await _repository.hasCard(id);
  }

  // Añadir carta
  Future<void> addCard({
    required PokemonCard card,
    double? purchasePrice,
    double? marketPrice,
    DateTime? purchaseDate,
    int quantity = 1,
    String? notes,
  }) async {
    try {
      await _repository.addCard(
        card: card,
        purchasePrice: purchasePrice,
        marketPrice: marketPrice,
        purchaseDate: purchaseDate,
        quantity: quantity,
        notes: notes,
      );
      await loadCards();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Actualizar carta
  Future<void> updateCard({
    required String id,
    double? purchasePrice,
    DateTime? purchaseDate,
    int? quantity,
    String? notes,
  }) async {
    try {
      await _repository.updateCard(
        id: id,
        purchasePrice: purchasePrice,
        purchaseDate: purchaseDate,
        quantity: quantity,
        notes: notes,
      );
      await loadCards();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Eliminar carta
  Future<void> deleteCard(String id) async {
    try {
      await _repository.deleteCard(id);
      await loadCards();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Incrementar cantidad
  Future<void> incrementQuantity(String id) async {
    try {
      await _repository.incrementQuantity(id);
      await loadCards();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Decrementar cantidad
  Future<void> decrementQuantity(String id) async {
    try {
      await _repository.decrementQuantity(id);
      await loadCards();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Estadísticas
  Future<Map<String, dynamic>> getStats() async {
    final investment = await _repository.getTotalInvestment();
    final marketValue = await _repository.getTotalMarketValue();
    final profit = marketValue - investment;

    return {
      'totalCards': totalCards,
      'uniqueCards': _cards.length,
      'investment': investment,
      'marketValue': marketValue,
      'profit': profit,
    };
  }
}