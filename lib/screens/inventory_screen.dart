import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tcgmasterdex/config/constants.dart';
import 'package:tcgmasterdex/providers/collection_provider.dart';
import 'package:tcgmasterdex/screens/card_detail_screen.dart';
import 'package:tcgmasterdex/screens/edit_card_screen.dart';
import 'package:tcgmasterdex/models/inventory_card.dart';
import 'package:tcgmasterdex/providers/inventory_provider.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

enum SortOption {
  nameAsc,
  nameDesc,
  priceAsc,
  priceDesc,
  dateNewest,
  dateOldest,
  setName,
}

class _InventoryScreenState extends State<InventoryScreen> {
  SortOption _currentSort = SortOption.dateNewest;

  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        context.read<InventoryProvider>().loadCards()
    );
  }

  List<InventoryCard> _sortCards(List<InventoryCard> cards) {
    final sorted = List<InventoryCard>.from(cards);

    switch (_currentSort) {
      case SortOption.nameAsc:
        sorted.sort((a, b) => a.cardData.name.compareTo(b.cardData.name));
        break;
      case SortOption.nameDesc:
        sorted.sort((a, b) => b.cardData.name.compareTo(a.cardData.name));
        break;
      case SortOption.priceAsc:
        sorted.sort((a, b) {
          final priceA = a.cardData.marketPrice ?? 0;
          final priceB = b.cardData.marketPrice ?? 0;
          return priceA.compareTo(priceB);
        });
        break;
      case SortOption.priceDesc:
        sorted.sort((a, b) {
          final priceA = a.cardData.marketPrice ?? 0;
          final priceB = b.cardData.marketPrice ?? 0;
          return priceB.compareTo(priceA);
        });
        break;
      case SortOption.dateNewest:
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortOption.dateOldest:
        sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case SortOption.setName:
        sorted.sort((a, b) => a.cardData.setName.compareTo(b.cardData.setName));
        break;
    }

    return sorted;
  }

  String _getSortLabel(SortOption option) {
    switch (option) {
      case SortOption.nameAsc:
        return 'Nombre (A-Z)';
      case SortOption.nameDesc:
        return 'Nombre (Z-A)';
      case SortOption.priceAsc:
        return 'Precio (menor a mayor)';
      case SortOption.priceDesc:
        return 'Precio (mayor a menor)';
      case SortOption.dateNewest:
        return 'Más recientes';
      case SortOption.dateOldest:
        return 'Más antiguos';
      case SortOption.setName:
        return 'Set';
    }
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(UIConstants.defaultPadding),
            child: Text(
              'Ordenar por',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ...SortOption.values.map((option) => ListTile(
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
          const SizedBox(height: UIConstants.defaultPadding),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Inventario'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: _showSortOptions,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<InventoryProvider>().loadCards();
            },
          ),
        ],
      ),
      body: Consumer<InventoryProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: UIConstants.defaultPadding),
                  Text('Error: ${provider.error}'),
                  const SizedBox(height: UIConstants.defaultPadding),
                  ElevatedButton(
                    onPressed: () => provider.loadCards(),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          if (provider.cards.isEmpty) {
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
                    'Inventario vacío',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Busca y añade tus primeras cartas',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          // Ordenar las cartas
          final sortedCards = _sortCards(provider.cards);

          return Column(
            children: [
              // Header con estadísticas
              Container(
                padding: const EdgeInsets.all(UIConstants.defaultPadding),
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatCard(
                      label: 'Cartas únicas',
                      value: provider.cards.length.toString(),
                      icon: Icons.style,
                    ),
                    _StatCard(
                      label: 'Total cartas',
                      value: provider.totalCards.toString(),
                      icon: Icons.layers,
                    ),
                  ],
                ),
              ),

              // Indicador de ordenamiento actual
              Container(
                padding: const EdgeInsets.symmetric(horizontal: UIConstants.defaultPadding, vertical: 8),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Row(
                  children: [
                    const Icon(Icons.sort, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      _getSortLabel(_currentSort),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

              // Grid de cartas
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: AppConstants.gridCrossAxisCount,
                    childAspectRatio: AppConstants.gridChildAspectRatio,
                    crossAxisSpacing: AppConstants.gridSpacing,
                    mainAxisSpacing: AppConstants.gridSpacing,
                  ),
                  itemCount: sortedCards.length,
                  itemBuilder: (context, index) {
                    final inventoryCard = sortedCards[index];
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
                        );
                      },
                      onDelete: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Eliminar carta'),
                            content: Text(
                              '¿Eliminar ${inventoryCard.cardData.name} del inventario?',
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
                          await provider.deleteCard(inventoryCard.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Carta eliminada'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 32),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _InventoryCardWidget extends StatelessWidget {
  final InventoryCard inventoryCard;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _InventoryCardWidget({
    required this.inventoryCard,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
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
              leading: const Icon(Icons.folder_open),
              title: const Text('Añadir a colección'),
              onTap: () {
                Navigator.pop(context);
                _showAddToCollectionDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Eliminar', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                onDelete();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showAddToCollectionDialog(BuildContext context) async {
    final collectionProvider = context.read<CollectionProvider>();

    // Asegurarnos de cargar colecciones primero
    await collectionProvider.loadCollections();

    if (!context.mounted) return;

    if (collectionProvider.collections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tienes colecciones. Créalas primero.'),
        ),
      );
      return;
    }

    // Obtener colecciones actuales de la carta
    final cardId = inventoryCard.cardData.id;
    print('🔍 Verificando colecciones para carta: $cardId'); // DEBUG

    final currentCollections = await collectionProvider.getCollectionsForCard(cardId);
    print('📂 Colecciones actuales: $currentCollections'); // DEBUG

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Añadir a colección'),
          content: SizedBox(
            width: double.maxFinite,
            child: FutureBuilder<List<int>>(
              future: collectionProvider.getCollectionsForCard(cardId),
              builder: (context, snapshot) {
                final currentCollectionIds = snapshot.data ?? [];

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: collectionProvider.collections.length,
                  itemBuilder: (context, index) {
                    final collection = collectionProvider.collections[index];
                    final isInCollection = currentCollectionIds.contains(collection.id);

                    return CheckboxListTile(
                      title: Text(collection.name),
                      subtitle: collection.description != null
                          ? Text(collection.description!)
                          : null,
                      value: isInCollection,
                      onChanged: (bool? value) async {
                        print('🎯 Cambiando estado para ${collection.name}: $value'); // DEBUG
                        print('   Card ID: $cardId'); // DEBUG
                        print('   Collection ID: ${collection.id}'); // DEBUG

                        try {
                          if (value == true) {
                            await collectionProvider.addCardToCollection(
                              cardId,
                              collection.id!,
                            );
                            print('✅ Carta añadida a ${collection.name}'); // DEBUG
                          } else {
                            await collectionProvider.removeCardFromCollection(
                              cardId,
                              collection.id!,
                            );
                            print('❌ Carta quitada de ${collection.name}'); // DEBUG
                          }

                          // Refrescar el diálogo
                          setDialogState(() {});
                        } catch (e) {
                          print('💥 Error: $e'); // DEBUG
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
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
        onLongPress: () => _showOptions(context), // <- CAMBIAR
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Imagen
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

                // Info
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