import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/api_service.dart';
import 'package:tcgmasterdex/widgets/pokemon_card.dart';
import '../config/constants.dart';
import 'card_detail_screen.dart';

enum SearchSortOption {
  nameAsc,
  nameDesc,
  numberAsc,
  numberDesc,
  priceAsc,
  priceDesc,
}

class SearchScreen extends StatefulWidget {
  final String query;

  const SearchScreen({super.key, required this.query});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final PokemonTCGService _apiService = PokemonTCGService();
  final ScrollController _scrollController = ScrollController();

  List<PokemonCard> _cards = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _currentPage = 1;
  bool _hasMorePages = true;
  SearchSortOption _currentSort = SearchSortOption.nameAsc;

  @override
  void initState() {
    super.initState();
    _searchCards();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      if (!_isLoadingMore && _hasMorePages) {
        _loadMoreCards();
      }
    }
  }

  Future<void> _searchCards() async {
    print('🔍 Buscando: ${widget.query}');

    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _currentPage = 1;
      _hasMorePages = true;
    });

    try {
      final response = await _apiService.smartSearch(
        query: widget.query,
        page: 1,
      );
      print('📦 Respuesta completa');

      final List<dynamic> cardsJson = response['data'] ?? [];
      final int totalCount = response['totalCount'] ?? 0;

      print('📊 Número de cartas encontradas: ${cardsJson.length} de $totalCount');

      if (!mounted) return;

      setState(() {
        _cards = cardsJson.map((json) => PokemonCard.fromJson(json)).toList();
        _isLoading = false;
        _hasMorePages = cardsJson.length < totalCount;
      });

      print('✅ Cartas procesadas: ${_cards.length}');
    } catch (e) {
      print('❌ Error: $e');

      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMoreCards() async {
    if (_isLoadingMore || !_hasMorePages) return;

    setState(() => _isLoadingMore = true);

    try {
      final response = await _apiService.smartSearch(
        query: widget.query,
        page: _currentPage + 1,
      );

      final List<dynamic> cardsJson = response['data'] ?? [];
      final int totalCount = response['totalCount'] ?? 0;

      if (!mounted) return;

      setState(() {
        _cards.addAll(
            cardsJson.map((json) => PokemonCard.fromJson(json)).toList()
        );
        _currentPage++;
        _isLoadingMore = false;
        _hasMorePages = _cards.length < totalCount;
      });

      print('📄 Página $_currentPage cargada. Total: ${_cards.length}');
    } catch (e) {
      print('❌ Error cargando más: $e');
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

  List<PokemonCard> _sortCards(List<PokemonCard> cards) {
    final sorted = List<PokemonCard>.from(cards);

    switch (_currentSort) {
      case SearchSortOption.nameAsc:
        sorted.sort((a, b) => a.name.compareTo(b.name));
        break;
      case SearchSortOption.nameDesc:
        sorted.sort((a, b) => b.name.compareTo(a.name));
        break;
      case SearchSortOption.numberAsc:
        sorted.sort((a, b) => a.number.compareTo(b.number));
        break;
      case SearchSortOption.numberDesc:
        sorted.sort((a, b) => b.number.compareTo(a.number));
        break;
      case SearchSortOption.priceAsc:
        sorted.sort((a, b) {
          final priceA = a.marketPrice ?? 0;
          final priceB = b.marketPrice ?? 0;
          return priceA.compareTo(priceB);
        });
        break;
      case SearchSortOption.priceDesc:
        sorted.sort((a, b) {
          final priceA = a.marketPrice ?? 0;
          final priceB = b.marketPrice ?? 0;
          return priceB.compareTo(priceA);
        });
        break;
    }

    return sorted;
  }

  String _getSortLabel(SearchSortOption option) {
    switch (option) {
      case SearchSortOption.nameAsc:
        return 'Nombre (A-Z)';
      case SearchSortOption.nameDesc:
        return 'Nombre (Z-A)';
      case SearchSortOption.numberAsc:
        return 'Número (menor a mayor)';
      case SearchSortOption.numberDesc:
        return 'Número (mayor a menor)';
      case SearchSortOption.priceAsc:
        return 'Precio (menor a mayor)';
      case SearchSortOption.priceDesc:
        return 'Precio (mayor a menor)';
    }
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Ordenar por',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ...SearchSortOption.values.map((option) => ListTile(
            leading: Icon(
              _currentSort == option ? Icons.check : Icons.sort,
              color: _currentSort == option
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            title: Text(_getSortLabel(option)),
            selected: _currentSort == option,
            onTap: () {
              setState(() => _currentSort = option);
              Navigator.pop(context);
            },
          )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Resultados: ${widget.query}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: _showSortOptions,
          ),
        ],
      ),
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
          : _cards.isEmpty
          ? const Center(child: Text('No se encontraron cartas'))
          : Column(
        children: [
          // Indicador de ordenamiento y resultados
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceVariant,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.sort, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      _getSortLabel(_currentSort),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                Text(
                  '${_cards.length} resultados',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),

          // Grid con paginación
          Expanded(
            child: GridView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: AppConstants.gridCrossAxisCount,
                childAspectRatio: AppConstants.gridChildAspectRatio,
                crossAxisSpacing: AppConstants.gridSpacing,
                mainAxisSpacing: AppConstants.gridSpacing,
              ),
              itemCount: _sortCards(_cards).length + (_isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                final sortedCards = _sortCards(_cards);

                // Mostrar indicador de carga al final
                if (index == sortedCards.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final card = sortedCards[index];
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
                              padding: const EdgeInsets.fromLTRB(0, 16.0, 0, 0),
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
          ),
        ],
      ),
    );
  }
}