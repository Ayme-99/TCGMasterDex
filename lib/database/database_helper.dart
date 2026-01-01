import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../config/constants.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, DbConstants.databaseName);

    return await openDatabase(
      path,
      version: 2, // <- INCREMENTAR VERSIÓN (era 1, ahora 2)
      onCreate: _createDB,
      onUpgrade: _upgradeDB, // <- NUEVO
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Tabla de cartas en inventario
    await db.execute('''
      CREATE TABLE ${DbConstants.tableCards} (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        set_id TEXT NOT NULL,
        set_name TEXT NOT NULL,
        number TEXT NOT NULL,
        rarity TEXT,
        image_url TEXT,
        purchase_price REAL,
        market_price REAL,
        purchase_date TEXT,
        quantity INTEGER DEFAULT 1,
        notes TEXT,
        card_data TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Tabla de colecciones
    await db.execute('''
      CREATE TABLE ${DbConstants.tableCollections} (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Tabla de relación cartas-colecciones
    await db.execute('''
      CREATE TABLE ${DbConstants.tableCardCollections} (
        card_id TEXT NOT NULL,
        collection_id INTEGER NOT NULL,
        added_at TEXT NOT NULL,
        PRIMARY KEY (card_id, collection_id),
        FOREIGN KEY (card_id) REFERENCES ${DbConstants.tableCards}(id) ON DELETE CASCADE,
        FOREIGN KEY (collection_id) REFERENCES ${DbConstants.tableCollections}(id) ON DELETE CASCADE
      )
    ''');
  }

  // Migración de base de datos
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Añadir columna market_price
      await db.execute('''
        ALTER TABLE ${DbConstants.tableCards}
        ADD COLUMN market_price REAL
      ''');
      print('✅ Base de datos actualizada: añadida columna market_price');
    }
  }

  // CRUD para Cartas
  Future<int> insertCard(Map<String, dynamic> card) async {
    final db = await database;
    return await db.insert(
      DbConstants.tableCards,
      card,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAllCards() async {
    final db = await database;
    return await db.query(
      DbConstants.tableCards,
      orderBy: 'created_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getCard(String id) async {
    final db = await database;
    final results = await db.query(
      DbConstants.tableCards,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> updateCard(String id, Map<String, dynamic> card) async {
    final db = await database;
    return await db.update(
      DbConstants.tableCards,
      card,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCard(String id) async {
    final db = await database;
    return await db.delete(
      DbConstants.tableCards,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // CRUD para Colecciones
  Future<int> insertCollection(Map<String, dynamic> collection) async {
    final db = await database;
    return await db.insert(DbConstants.tableCollections, collection);
  }

  Future<List<Map<String, dynamic>>> getAllCollections() async {
    final db = await database;
    return await db.query(
      DbConstants.tableCollections,
      orderBy: 'created_at DESC',
    );
  }

  Future<int> updateCollection(int id, Map<String, dynamic> collection) async {
    final db = await database;
    return await db.update(
      DbConstants.tableCollections,
      collection,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCollection(int id) async {
    final db = await database;
    return await db.delete(
      DbConstants.tableCollections,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Relación Cartas-Colecciones
  Future<int> addCardToCollection(String cardId, int collectionId) async {
    final db = await database;
    return await db.insert(
      DbConstants.tableCardCollections,
      {
        'card_id': cardId,
        'collection_id': collectionId,
        'added_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<int> removeCardFromCollection(String cardId, int collectionId) async {
    final db = await database;
    return await db.delete(
      DbConstants.tableCardCollections,
      where: 'card_id = ? AND collection_id = ?',
      whereArgs: [cardId, collectionId],
    );
  }

  Future<List<Map<String, dynamic>>> getCardsInCollection(int collectionId) async {
    final db = await database;
    return await db.query(
      DbConstants.tableCardCollections,
      where: 'collection_id = ?',
      whereArgs: [collectionId],
    );
  }

  // Estadísticas
  Future<double> getTotalInvestment() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT SUM(purchase_price * quantity) as total 
      FROM ${DbConstants.tableCards}
      WHERE purchase_price IS NOT NULL
    ''');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalMarketValue() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT SUM(market_price * quantity) as total 
      FROM ${DbConstants.tableCards}
      WHERE market_price IS NOT NULL
    ''');
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<int> getTotalCards() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT SUM(quantity) as total FROM ${DbConstants.tableCards}
    ''');
    return (result.first['total'] as int?) ?? 0;
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }

  Future<void> debugCardCollections() async {
    final db = await database;
    final results = await db.query('card_collections');
    print('🗂️ DEBUG card_collections:');
    for (var row in results) {
      print('  - card_id: ${row['card_id']}, collection_id: ${row['collection_id']}');
    }
  }
}