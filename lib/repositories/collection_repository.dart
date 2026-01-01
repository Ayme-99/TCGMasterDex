import '../database/database_helper.dart';
import '../models/collection.dart';

class CollectionRepository {
  final DatabaseHelper _db = DatabaseHelper.instance;

  // Obtener todas las colecciones
  Future<List<Collection>> getAllCollections() async {
    final maps = await _db.getAllCollections();
    return maps.map((map) => Collection.fromMap(map)).toList();
  }

  // Crear colección
  Future<int> createCollection({
    required String name,
    String? description,
  }) async {
    final now = DateTime.now();
    final collection = Collection(
      name: name,
      description: description,
      createdAt: now,
      updatedAt: now,
    );
    return await _db.insertCollection(collection.toMap());
  }

  // Actualizar colección
  Future<void> updateCollection({
    required int id,
    required String name,
    String? description,
  }) async {
    await _db.updateCollection(
      id,
      {
        'name': name,
        'description': description,
        'updated_at': DateTime.now().toIso8601String(),
      },
    );
  }

  // Eliminar colección
  Future<void> deleteCollection(int id) async {
    await _db.deleteCollection(id);
  }

  // Añadir carta a colección
  Future<void> addCardToCollection(String cardId, int collectionId) async {
    await _db.addCardToCollection(cardId, collectionId);
  }

  // Quitar carta de colección
  Future<void> removeCardFromCollection(String cardId, int collectionId) async {
    await _db.removeCardFromCollection(cardId, collectionId);
  }

  // Obtener cartas de una colección
  Future<List<Map<String, dynamic>>> getCardsInCollection(int collectionId) async {
    return await _db.getCardsInCollection(collectionId);
  }

  // Obtener colecciones de una carta
  Future<List<int>> getCollectionsForCard(String cardId) async {
    final db = await _db.database;
    final results = await db.query(
      'card_collections',
      columns: ['collection_id'],
      where: 'card_id = ?',
      whereArgs: [cardId],
    );
    return results.map((row) => row['collection_id'] as int).toList();
  }

  Future<List<String>> getCardIdsInCollection(int collectionId) async {
    final db = await _db.database;
    final results = await db.query(
      'card_collections',
      columns: ['card_id'],
      where: 'collection_id = ?',
      whereArgs: [collectionId],
    );
    return results.map((row) => row['card_id'] as String).toList();
  }
}