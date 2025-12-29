import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/pokemon_card.dart';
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

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.searchCards(query: widget.query);
      print('📦 Respuesta completa: $response');

      final List<dynamic> cardsJson = response['data'] ?? [];
      print('📊 Número de cartas encontradas: ${cardsJson.length}');

      setState(() {
        _cards = cardsJson.map((json) => PokemonCard.fromJson(json)).toList();
        _isLoading = false;
      });

      print('✅ Cartas procesadas: ${_cards.length}');
    } catch (e) {
      print('❌ Error: $e');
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
          ],
        ),
      )
          : _error != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _searchCards,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      )
          : _cards.isEmpty
          ? const Center(child: Text('No se encontraron cartas'))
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
                // TODO: Mostrar detalles de la carta
                print('Card tapped: ${card.name}');
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding:  EdgeInsets.fromLTRB(0,16.0, 0, 0),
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