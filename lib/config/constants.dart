import 'package:flutter/material.dart';

// API Configuration
class ApiConstants {
  static const String baseUrl = 'https://api.pokemontcg.io/v2';
  static const String apiKey = 'e59277fd-63e2-438f-9f52-c8e80090ce2c';
  static const int defaultPageSize = 20;
  static const Duration requestTimeout = Duration(seconds: 20); // <- Cambia de 10 a 20
}

// App Configuration
class AppConstants {
  static const String appName = 'TCGMasterDex';
  static const String appVersion = '0.0.2';
  static const String currency = '€';

  // Grid Configuration
  static const int gridCrossAxisCount = 2;
  static const double gridChildAspectRatio = 0.7;
  static const double gridSpacing = 8.0;
}

// Database Configuration
class DbConstants {
  static const String databaseName = 'tcgmasterdex.db';
  static const int databaseVersion = 1;

  // Table Names
  static const String tableCards = 'cards';
  static const String tableCollections = 'collections';
  static const String tableCardCollections = 'card_collections';
}

// UI Constants
class UIConstants {
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;

  static const double borderRadius = 12.0;
  static const double cardElevation = 2.0;

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
}

// Color Scheme (si quieres personalizar más adelante)
class AppColors {
  static const Color primary = Colors.deepPurple;
  static const Color secondary = Colors.purpleAccent;
  static const Color success = Colors.green;
  static const Color warning = Colors.orange;
  static const Color error = Colors.red;
}

// Rarity Colors (para las cartas)
class RarityColors {
  static Color getColor(String? rarity) {
    switch (rarity?.toLowerCase()) {
      case 'common':
        return Colors.grey;
      case 'uncommon':
        return Colors.green;
      case 'rare':
        return Colors.blue;
      case 'rare holo':
      case 'rare holo ex':
      case 'rare holo gx':
      case 'rare holo v':
      case 'rare holo vmax':
        return Colors.purple;
      case 'rare ultra':
      case 'rare secret':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }
}

// Storage Keys (para SharedPreferences)
class StorageKeys {
  static const String lastSearchQuery = 'last_search_query';
  static const String userCurrency = 'user_currency';
  static const String darkMode = 'dark_mode';
  static const String sortBy = 'sort_by';
}