import 'package:flutter/material.dart';
import 'package:tcgmasterdex/screens/card_detail_screen.dart';
import 'package:tcgmasterdex/widgets/pokemon_card.dart';
import '../services/api_service.dart';
import '../models/inventory_card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tcgmasterdex/config/constants.dart';

class SearchScreen extends StatefulWidget {
  final String query;

  const SearchScreen({super.key, required this.query});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final PokemonTCGService _apiService = PokemonTCGService();
  List<PokemonCard> _cards = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _searchCards();
  }

  Future<void> _searchCards() async {
    print('🔍 Buscando: ${widget.query}');

    if (!mounted) return; // <- AÑADE ESTA LÍNEA

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.smartSearch(query: widget.query);
      print('📦 Respuesta completa');

      final List<dynamic> cardsJson = response['data'] ?? [];
      print('📊 Número de cartas encontradas: ${cardsJson.length}');

      if (!mounted) return; // <- AÑADE ESTA LÍNEA

      setState(() {
        _cards = cardsJson.map((json) => PokemonCard.fromJson(json)).toList();
        _isLoading = false;
      });

      print('✅ Cartas procesadas: ${_cards.length}');
    } catch (e) {
      print('❌ Error: $e');

      if (!mounted) return; // <- AÑADE ESTA LÍNEA

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Resultados: ${widget.query}')),
      body: _isLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text('Buscando ${widget.query}...'),
            const SizedBox(height: 8),
            Text(
              'La API puede tardar unos segundos',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      )
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'Servidor no disponible',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'La API de PokémonTCG está experimentando problemas.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _searchCards,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      )
          : GridView.builder(
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: AppConstants.gridCrossAxisCount,
          childAspectRatio: AppConstants.gridChildAspectRatio,
          crossAxisSpacing: AppConstants.gridSpacing,
          mainAxisSpacing: AppConstants.gridSpacing,
        ),

        itemCount: _cards.length,
        itemBuilder: (context, index) {
          final card = _cards[index];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CardDetailScreen(card: card),
                  ),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(0,16.0, 0, 0),
                        child: CachedNetworkImage(
                          imageUrl: card.imageUrl,
                          fit: BoxFit.contain,
                          placeholder: (context, url) =>
                          const Center(child: CircularProgressIndicator()),
                          errorWidget: (context, url, error) =>
                          const Center(child: Icon(Icons.broken_image, size: 48)),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${card.setName} #${card.number}',
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (card.marketPrice != null)
                          Text(
                            '${card.marketPrice!.toStringAsFixed(2)}€',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}