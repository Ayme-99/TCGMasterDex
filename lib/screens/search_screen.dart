import 'package:flutter/material.dart';
import 'package:tcgmasterdex/config/constants.dart';
import 'package:tcgmasterdex/screens/card_detail_screen.dart';
import 'package:tcgmasterdex/services/tcgdex_service.dart';
import 'package:tcgmasterdex/widgets/cards/card_grid_item.dart';
import 'package:tcgmasterdex/widgets/common/empty_state.dart';
import 'package:tcgmasterdex/widgets/common/error_display.dart';
import 'package:tcgmasterdex/widgets/common/loading_indicator.dart';
import 'package:tcgmasterdex/widgets/dialogs/sort_bottom_sheet.dart';
import 'package:tcgmasterdex/widgets/pokemon_card.dart';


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
  final TCGDexService _apiService = TCGDexService();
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
      final response = await _apiService.searchCards(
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
      final response = await _apiService.searchCards(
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
      builder: (context) => SortBottomSheet<SearchSortOption>(
        currentSort: _currentSort,
        options: SearchSortOption.values,
        getLabel: _getSortLabel,
        onSelected: (option) => setState(() => _currentSort = option),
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
          ? LoadingIndicator(
        message: 'Buscando ${widget.query}...\nLa API puede tardar unos segundos',
      )
          : _error != null
          ? ErrorDisplay(
        title: 'Servidor no disponible',
        message: 'Error al buscar cartas. Intenta de nuevo.',
        onRetry: _searchCards,
      )
          : _cards.isEmpty
          ? const EmptyState(
        icon: Icons.search_off,
        title: 'Sin resultados',
        message: 'No se encontraron cartas',
      )
          : Column(
        children: [
          // Indicador de ordenamiento y resultados
          Container(
            padding: const EdgeInsets.symmetric(horizontal: UIConstants.defaultPadding, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                      padding: EdgeInsets.all(UIConstants.defaultPadding),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final card = sortedCards[index];
                return CardGridItem(
                  card: card,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CardDetailScreen(card: card),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}