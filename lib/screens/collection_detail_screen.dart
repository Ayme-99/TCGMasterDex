import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tcgmasterdex/database/database_helper.dart';
import '../models/collection.dart';
import '../models/inventory_card.dart';
import '../providers/collection_provider.dart';
import '../providers/inventory_provider.dart';
import '../config/constants.dart';
import 'card_detail_screen.dart';
import 'edit_card_screen.dart';

class CollectionDetailScreen extends StatefulWidget {
  final Collection collection;

  const CollectionDetailScreen({super.key, required this.collection});

  @override
  State<CollectionDetailScreen> createState() => _CollectionDetailScreenState();
}

class _CollectionDetailScreenState extends State<CollectionDetailScreen> {
  List<InventoryCard> _cards = [];
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCards();
    });
  }

  Future<void> _loadCards() async {
    setState(() => _isLoading = true);

    try {
      final collectionProvider = context.read<CollectionProvider>();
      final inventoryProvider = context.read<InventoryProvider>();

      // DEBUG
      await DatabaseHelper.instance.debugCardCollections();

      // Cargar todas las cartas del inventario
      await inventoryProvider.loadCards();
      print('📦 Total cartas en inventario: ${inventoryProvider.cards.length}');

      // Obtener IDs de cartas en esta colección
      final cardsData = await collectionProvider.repository.getCardsInCollection(widget.collection.id!);
      print('🔍 Cartas en colección ${widget.collection.name}: ${cardsData.length}');

      final cardIds = cardsData.map((c) {
        print('  - Card ID en colección: ${c['card_id']}');
        return c['card_id'] as String;
      }).toSet();

      // Filtrar cartas del inventario que están en esta colección
      _cards = inventoryProvider.cards.where((card) {
        final isInCollection = cardIds.contains(card.cardData.id);
        if (isInCollection) {
          print('✅ Carta encontrada: ${card.cardData.name} (${card.cardData.id})');
        }
        return isInCollection;
      }).toList();

      print('📊 Total cartas filtradas para mostrar: ${_cards.length}');

      // Calcular estadísticas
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.collection.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCards,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
          ? _buildEmptyState()
          : Column(
        children: [
          _buildStatsHeader(),
          Expanded(child: _buildCardGrid()),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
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
        return _InventoryCardWidget(
          inventoryCard: inventoryCard,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CardDetailScreen(
                  card: inventoryCard.cardData,
                ),
              ),
            );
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
          onRemove: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Quitar de colección'),
                content: Text(
                  '¿Quitar ${inventoryCard.cardData.name} de "${widget.collection.name}"?\n\nLa carta permanecerá en el inventario.',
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
                widget.collection.id!,
              );
              _loadCards();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Carta quitada de la colección'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            }
          },
        );
      },
    );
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
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  const _InventoryCardWidget({
    required this.inventoryCard,
    required this.onTap,
    required this.onEdit,
    required this.onRemove,
  });

  void _showOptions(BuildContext context) {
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
                onTap();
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
              leading: const Icon(Icons.remove_circle_outline, color: Colors.orange),
              title: const Text('Quitar de colección', style: TextStyle(color: Colors.orange)),
              onTap: () {
                Navigator.pop(context);
                onRemove();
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
      child: InkWell(
        onTap: onTap,
        onLongPress: () => _showOptions(context),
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