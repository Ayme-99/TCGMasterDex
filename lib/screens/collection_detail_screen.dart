import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tcgmasterdex/models/collection.dart';
import 'package:tcgmasterdex/models/inventory_card.dart';
import 'package:tcgmasterdex/providers/collection_provider.dart';
import 'package:tcgmasterdex/providers/inventory_provider.dart';
import 'package:tcgmasterdex/config/constants.dart';
import 'package:tcgmasterdex/screens/card_detail_screen.dart';
import 'package:tcgmasterdex/screens/edit_card_screen.dart';

class CollectionDetailScreen extends StatefulWidget {
  final Collection? collection;
  final bool showUncategorized;

  const CollectionDetailScreen({
    super.key,
    this.collection,
    this.showUncategorized = false,
  });

  @override
  State<CollectionDetailScreen> createState() => _CollectionDetailScreenState();
}

class _CollectionDetailScreenState extends State<CollectionDetailScreen> {
  List<InventoryCard> _cards = [];
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  bool _isSelectionMode = false;
  Set<String> _selectedCardIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCards();
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedCardIds.clear();
      }
    });
  }

  void _toggleCardSelection(String cardId) {
    setState(() {
      if (_selectedCardIds.contains(cardId)) {
        _selectedCardIds.remove(cardId);
      } else {
        _selectedCardIds.add(cardId);
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selectedCardIds = _cards.map((c) => c.cardData.id).toSet();
    });
  }

  void _deselectAll() {
    setState(() {
      _selectedCardIds.clear();
    });
  }

  Future<void> _deleteSelected() async {
    if (_selectedCardIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar selección'),
        content: Text(
          widget.showUncategorized
              ? '¿Eliminar ${_selectedCardIds.length} carta(s) del inventario?\n\nEsta acción no se puede deshacer.'
              : '¿Quitar ${_selectedCardIds.length} carta(s) de "${widget.collection!.name}"?\n\nLas cartas permanecerán en el inventario.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final collectionProvider = context.read<CollectionProvider>();
      final inventoryProvider = context.read<InventoryProvider>();

      for (var cardId in _selectedCardIds) {
        if (widget.showUncategorized) {
          // Eliminar del inventario
          await inventoryProvider.deleteCard(cardId);
        } else {
          // Quitar de la colección
          await collectionProvider.removeCardFromCollection(
            cardId,
            widget.collection!.id!,
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.showUncategorized
                  ? '${_selectedCardIds.length} carta(s) eliminadas'
                  : '${_selectedCardIds.length} carta(s) quitadas de la colección',
            ),
            backgroundColor: Colors.orange,
          ),
        );

        setState(() {
          _isSelectionMode = false;
          _selectedCardIds.clear();
        });

        _loadCards();
      }
    }
  }

  Future<void> _loadCards() async {
    setState(() => _isLoading = true);

    try {
      final collectionProvider = context.read<CollectionProvider>();
      final inventoryProvider = context.read<InventoryProvider>();

      await inventoryProvider.loadCards();
      print('📦 Total cartas en inventario: ${inventoryProvider.cards.length}');

      if (widget.showUncategorized) {
        // Modo: Cartas sin colección
        await collectionProvider.loadCollections();

        final cardsInCollections = <String>{};
        for (var collection in collectionProvider.collections) {
          final cardIds = await collectionProvider.repository.getCardsInCollection(collection.id!);
          cardsInCollections.addAll(cardsInCollections);
        }

        _cards = inventoryProvider.cards
            .where((card) => !cardsInCollections.contains(card.cardData.id))
            .toList();

        print('📊 Cartas sin colección: ${_cards.length}');
      } else {
        // Modo: Colección específica
        final cardsData = await collectionProvider.repository.getCardsInCollection(widget.collection!.id!);
        print('🔍 Cartas en colección ${widget.collection!.name}: ${cardsData.length}');

        final cardIds = cardsData.map((c) => c['card_id'] as String).toSet();

        _cards = inventoryProvider.cards
            .where((card) => cardIds.contains(card.cardData.id))
            .toList();

        print('📊 Total cartas filtradas para mostrar: ${_cards.length}');
      }

      _calculateStats();

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('❌ Error cargando cartas: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _calculateStats() {
    if (_cards.isEmpty) {
      _stats = {
        'totalCards': 0,
        'uniqueCards': 0,
        'totalInvestment': 0.0,
        'totalMarketValue': 0.0,
        'profit': 0.0,
      };
      return;
    }

    int totalCards = 0;
    double totalInvestment = 0.0;
    double totalMarketValue = 0.0;

    for (var card in _cards) {
      totalCards += card.quantity;

      if (card.purchasePrice != null) {
        totalInvestment += card.purchasePrice! * card.quantity;
      }

      if (card.marketPrice != null) {
        totalMarketValue += card.marketPrice! * card.quantity;
      }
    }

    _stats = {
      'totalCards': totalCards,
      'uniqueCards': _cards.length,
      'totalInvestment': totalInvestment,
      'totalMarketValue': totalMarketValue,
      'profit': totalMarketValue - totalInvestment,
    };
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.showUncategorized
        ? 'Sin colección'
        : widget.collection!.name;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isSelectionMode
              ? '${_selectedCardIds.length} seleccionada(s)'
              : title,
        ),
        leading: _isSelectionMode
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: _toggleSelectionMode,
        )
            : null,
        actions: [
          if (_isSelectionMode) ...[
            if (_selectedCardIds.length == _cards.length)
              IconButton(
                icon: const Icon(Icons.deselect),
                onPressed: _deselectAll,
                tooltip: 'Deseleccionar todo',
              )
            else
              IconButton(
                icon: const Icon(Icons.select_all),
                onPressed: _selectAll,
                tooltip: 'Seleccionar todo',
              ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _selectedCardIds.isEmpty ? null : _deleteSelected,
              tooltip: 'Eliminar selección',
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.checklist),
              onPressed: _toggleSelectionMode,
              tooltip: 'Selección múltiple',
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadCards,
            ),
          ],
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
          ? _buildEmptyState()
          : Column(
        children: [
          if (!_isSelectionMode) _buildStatsHeader(),
          Expanded(child: _buildCardGrid()),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    if (widget.showUncategorized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 100,
              color: Colors.green[300],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            Text(
              'Todas las cartas organizadas',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No hay cartas sin colección',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 100,
            color: Colors.grey[400],
          ),
          const SizedBox(height: UIConstants.defaultPadding),
          Text(
            'Colección vacía',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Añade cartas desde el inventario',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsHeader() {
    final totalInvestment = _stats['totalInvestment'] as double;
    final totalMarketValue = _stats['totalMarketValue'] as double;
    final profit = _stats['profit'] as double;
    final hasInvestment = totalInvestment > 0;
    final hasMarketValue = totalMarketValue > 0;

    return Container(
      padding: const EdgeInsets.all(UIConstants.defaultPadding),
      color: Theme.of(context).colorScheme.surfaceVariant,
      child: Column(
        children: [
          // Contador de cartas
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatCard(
                icon: Icons.style,
                label: 'Cartas únicas',
                value: _stats['uniqueCards'].toString(),
                color: Colors.blue,
              ),
              _StatCard(
                icon: Icons.layers,
                label: 'Total cartas',
                value: _stats['totalCards'].toString(),
                color: Colors.purple,
              ),
            ],
          ),

          const SizedBox(height: UIConstants.defaultPadding),
          const Divider(),
          const SizedBox(height: UIConstants.defaultPadding),

          // Inversión y valor
          Row(
            children: [
              // Inversión
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.euro, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          'Inversión',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasInvestment ? '${totalInvestment.toStringAsFixed(2)}€' : 'Sin datos',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: hasInvestment ? null : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              // Valor de mercado
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.trending_up, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          'Valor mercado',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasMarketValue ? '${totalMarketValue.toStringAsFixed(2)}€' : 'Sin datos',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: hasMarketValue ? Colors.green : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Ganancia/Pérdida
          if (hasInvestment && hasMarketValue) ...[
            const SizedBox(height: UIConstants.defaultPadding),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: profit >= 0 ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: profit >= 0 ? Colors.green : Colors.red,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    profit >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
                    color: profit >= 0 ? Colors.green : Colors.red,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${profit >= 0 ? '+' : ''}${profit.toStringAsFixed(2)}€',
                    style: TextStyle(
                      color: profit >= 0 ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: AppConstants.gridCrossAxisCount,
        childAspectRatio: AppConstants.gridChildAspectRatio,
        crossAxisSpacing: AppConstants.gridSpacing,
        mainAxisSpacing: AppConstants.gridSpacing,
      ),
      itemCount: _cards.length,
      itemBuilder: (context, index) {
        final inventoryCard = _cards[index];
        final isSelected = _selectedCardIds.contains(inventoryCard.cardData.id);

        return _InventoryCardWidget(
          inventoryCard: inventoryCard,
          showUncategorized: widget.showUncategorized,
          collectionId: widget.collection?.id,
          isSelectionMode: _isSelectionMode,
          isSelected: isSelected,
          onTap: () {
            if (_isSelectionMode) {
              _toggleCardSelection(inventoryCard.cardData.id);
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CardDetailScreen(
                    card: inventoryCard.cardData,
                  ),
                ),
              );
            }
          },
          onEdit: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EditCardScreen(
                  inventoryCard: inventoryCard,
                ),
              ),
            ).then((_) => _loadCards());
          },
          onAction: () async {
            if (widget.showUncategorized) {
              await _showAddToCollectionDialog(inventoryCard);
            } else {
              await _showRemoveFromCollectionDialog(inventoryCard);
            }
            _loadCards();
          },
        );
      },
    );
  }

  Future<void> _showAddToCollectionDialog(InventoryCard inventoryCard) async {
    final collectionProvider = context.read<CollectionProvider>();
    await collectionProvider.loadCollections();

    if (!mounted) return;

    if (collectionProvider.collections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tienes colecciones. Créalas primero.'),
        ),
      );
      return;
    }

    final selectedCollections = <int>{};

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Añadir a colección'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: collectionProvider.collections.length,
              itemBuilder: (context, index) {
                final collection = collectionProvider.collections[index];
                final isSelected = selectedCollections.contains(collection.id);

                return CheckboxListTile(
                  title: Text(collection.name),
                  subtitle: collection.description != null
                      ? Text(collection.description!)
                      : null,
                  value: isSelected,
                  onChanged: (bool? value) {
                    setDialogState(() {
                      if (value == true) {
                        selectedCollections.add(collection.id!);
                      } else {
                        selectedCollections.remove(collection.id);
                      }
                    });
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                for (var collectionId in selectedCollections) {
                  await collectionProvider.addCardToCollection(
                    inventoryCard.cardData.id,
                    collectionId,
                  );
                }

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Añadida a ${selectedCollections.length} colección(es)',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRemoveFromCollectionDialog(InventoryCard inventoryCard) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitar de colección'),
        content: Text(
          '¿Quitar ${inventoryCard.cardData.name} de "${widget.collection!.name}"?\n\nLa carta permanecerá en el inventario.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<CollectionProvider>().removeCardFromCollection(
        inventoryCard.cardData.id,
        widget.collection!.id!,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Carta quitada de la colección'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _InventoryCardWidget extends StatelessWidget {
  final InventoryCard inventoryCard;
  final bool showUncategorized;
  final int? collectionId;
  final bool isSelectionMode; // <- NUEVO
  final bool isSelected; // <- NUEVO
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onAction;

  const _InventoryCardWidget({
    required this.inventoryCard,
    required this.showUncategorized,
    this.collectionId,
    required this.isSelectionMode, // <- NUEVO
    required this.isSelected, // <- NUEVO
    required this.onTap,
    required this.onEdit,
    required this.onAction,
  });

  void _showOptions(BuildContext context) {
    if (isSelectionMode) return; // No mostrar menú en modo selección

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('Ver detalles'),
              onTap: () {
                Navigator.pop(context);
                // onTap ya navega a detalles
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Editar'),
              onTap: () {
                Navigator.pop(context);
                onEdit();
              },
            ),
            ListTile(
              leading: Icon(
                showUncategorized ? Icons.folder_open : Icons.remove_circle_outline,
                color: showUncategorized ? Colors.blue : Colors.orange,
              ),
              title: Text(
                showUncategorized ? 'Añadir a colección' : 'Quitar de colección',
                style: TextStyle(
                  color: showUncategorized ? Colors.blue : Colors.orange,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                onAction();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = inventoryCard.cardData;

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isSelected ? Theme.of(context).colorScheme.primaryContainer : null,
      child: InkWell(
        onTap: onTap,
        onLongPress: isSelectionMode ? null : () => _showOptions(context),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, UIConstants.defaultPadding, 0, 0),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (inventoryCard.purchasePrice != null)
                            Text(
                              '${inventoryCard.purchasePrice!.toStringAsFixed(2)}€',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          if (inventoryCard.marketPrice != null)
                            Text(
                              '${inventoryCard.marketPrice!.toStringAsFixed(2)}€',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Checkbox de selección
            if (isSelectionMode)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey,
                    size: 28,
                  ),
                ),
              ),

            // Badge de cantidad
            if (inventoryCard.quantity > 1)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'x${inventoryCard.quantity}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}