import 'package:flutter/foundation.dart';
import '../models/collection.dart';
import '../repositories/collection_repository.dart';

class CollectionProvider extends ChangeNotifier {
  final CollectionRepository _repository = CollectionRepository();
  CollectionRepository get repository => _repository;

  List<Collection> _collections = [];
  bool _isLoading = false;
  String? _error;

  List<Collection> get collections => _collections;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Cargar todas las colecciones
  Future<void> loadCollections() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _collections = await _repository.getAllCollections();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Crear colección
  Future<void> createCollection({
    required String name,
    String? description,
  }) async {
    try {
      await _repository.createCollection(
        name: name,
        description: description,
      );
      await loadCollections();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Actualizar colección
  Future<void> updateCollection({
    required int id,
    required String name,
    String? description,
  }) async {
    try {
      await _repository.updateCollection(
        id: id,
        name: name,
        description: description,
      );
      await loadCollections();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Eliminar colección
  Future<void> deleteCollection(int id) async {
    try {
      await _repository.deleteCollection(id);
      await loadCollections();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Añadir carta a colección
  Future<void> addCardToCollection(String cardId, int collectionId) async {
    try {
      await _repository.addCardToCollection(cardId, collectionId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Quitar carta de colección
  Future<void> removeCardFromCollection(String cardId, int collectionId) async {
    try {
      await _repository.removeCardFromCollection(cardId, collectionId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  // Obtener colecciones de una carta
  Future<List<int>> getCollectionsForCard(String cardId) async {
    return await _repository.getCollectionsForCard(cardId);
  }
}