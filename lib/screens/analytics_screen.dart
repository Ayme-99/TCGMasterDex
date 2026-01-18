import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:tcgmasterdex/database/database_helper.dart';
import 'package:tcgmasterdex/services/tcgdex_service.dart';
import '../providers/inventory_provider.dart';
import '../config/constants.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  Map<String, dynamic> _analytics = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAnalytics();
    });
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);

    try {
      final provider = context.read<InventoryProvider>();
      await provider.loadCards();

      final cards = provider.cards;

      // Distribución por rareza
      final rarityMap = <String, int>{};
      for (var card in cards) {
        final rarity = card.cardData.rarity ?? 'Unknown';
        rarityMap[rarity] = (rarityMap[rarity] ?? 0) + card.quantity;
      }

      // Distribución por set
      final setMap = <String, int>{};
      for (var card in cards) {
        final set = card.cardData.setName;
        setMap[set] = (setMap[set] ?? 0) + card.quantity;
      }

      // Cartas añadidas recientemente (últimos 7 días)
      final now = DateTime.now();
      final recentCards = cards.where((card) {
        final daysDiff = now.difference(card.createdAt).inDays;
        return daysDiff <= 7;
      }).toList();

      // Valor total
      double totalValue = 0;
      for (var card in cards) {
        if (card.marketPrice != null) {
          totalValue += card.marketPrice! * card.quantity;
        }
      }

      // Rareza más común
      String? mostCommonRarity;
      int maxCount = 0;
      rarityMap.forEach((rarity, count) {
        if (count > maxCount) {
          maxCount = count;
          mostCommonRarity = rarity;
        }
      });

      if (mounted) {
        setState(() {
          _analytics = {
            'rarityDistribution': rarityMap,
            'setDistribution': setMap,
            'recentCards': recentCards.length,
            'totalValue': totalValue,
            'totalCards': cards.fold<int>(0, (sum, card) => sum + card.quantity),
            'uniqueCards': cards.length,
            'rarityTypes': rarityMap.length,
            'mostCommonRarity': mostCommonRarity,
          };
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error cargando analytics: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateMissingRarities() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final provider = context.read<InventoryProvider>();
      final service = TCGDexService();

      int updated = 0;

      for (var inventoryCard in provider.cards) {
        // Solo actualizar si no tiene rareza o es "Unknown"
        if (inventoryCard.cardData.rarity == null ||
            inventoryCard.cardData.rarity == 'Unknown' ||
            inventoryCard.cardData.rarity!.isEmpty) {

          try {
            print('🔍 Actualizando rareza: ${inventoryCard.cardData.name}');

            final details = await service.getCardDetails(inventoryCard.cardData.id);

            if (details != null && details['rarity'] != null) {
              final updatedCardData = inventoryCard.cardData.toJson();
              updatedCardData['rarity'] = details['rarity'];

              await DatabaseHelper.instance.updateCard(
                inventoryCard.cardData.id,
                {'card_data': jsonEncode(updatedCardData)},
              );

              updated++;
              print('✅ ${inventoryCard.cardData.name} -> ${details['rarity']}');
            }
          } catch (e) {
            print('❌ Error actualizando ${inventoryCard.cardData.name}: $e');
          }
        }
      }

      print('🎯 Total rarezas actualizadas: $updated');

      if (updated > 0) {
        // Recargar inventario y analytics
        await provider.loadCards();
        await _loadAnalytics();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$updated rareza(s) actualizada(s)'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Todas las rarezas están actualizadas'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      }
    } catch (e) {
      print('Error actualizando rarezas: $e');
      if (mounted) {
        setState(() => _isLoading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Análisis de Colección'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _updateMissingRarities,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _analytics['totalCards'] == 0
          ? _buildEmptyState()
          : RefreshIndicator(
        onRefresh: _loadAnalytics,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(UIConstants.defaultPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSummaryCards(),
              const SizedBox(height: UIConstants.largePadding),
              _buildRarityChart(),
              const SizedBox(height: UIConstants.largePadding),
              _buildSetDistribution(),
              const SizedBox(height: UIConstants.largePadding),
              _buildPriceDistribution(),
              const SizedBox(height: UIConstants.largePadding),
              _buildInsights(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 100,
            color: Colors.grey[400],
          ),
          const SizedBox(height: UIConstants.defaultPadding),
          Text(
            'Sin datos para analizar',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Añade cartas a tu inventario',
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.summarize,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Resumen de Colección',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.style,
                    label: 'Total Cartas',
                    value: _analytics['totalCards'].toString(),
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: UIConstants.defaultPadding),
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.attach_money,
                    label: 'Valor Total',
                    value: '\$${_analytics['totalValue'].toStringAsFixed(0)}',
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.stars,
                    label: 'Tipos Rareza',
                    value: _analytics['rarityTypes'].toString(),
                    color: Colors.purple,
                  ),
                ),
                const SizedBox(width: UIConstants.defaultPadding),
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.schedule,
                    label: 'Añadidos (7d)',
                    value: _analytics['recentCards'].toString(),
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRarityChart() {
    final rarityData = _analytics['rarityDistribution'] as Map<String, int>;

    if (rarityData.isEmpty) {
      return const SizedBox.shrink();
    }

    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
    ];

    int colorIndex = 0;
    final sections = rarityData.entries.map((entry) {
      final color = colors[colorIndex % colors.length];
      colorIndex++;
      final percentage = (entry.value / _analytics['totalCards'] * 100);

      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${percentage.toStringAsFixed(0)}%',
        color: color,
        radius: 100,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.pie_chart,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Distribución por Rareza',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            SizedBox(
              height: 250,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: rarityData.entries.map((entry) {
                final index = rarityData.keys.toList().indexOf(entry.key);
                final color = colors[index % colors.length];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('${entry.key} (${entry.value})'),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetDistribution() {
    final setData = _analytics['setDistribution'] as Map<String, int>;

    if (setData.isEmpty) {
      return const SizedBox.shrink();
    }

    // Ordenar por cantidad (top 5)
    final topSets = setData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final displaySets = topSets.take(5).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bar_chart,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Top 5 Sets',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            ...displaySets.map((entry) {
              final percentage = (entry.value / _analytics['totalCards'] * 100);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${entry.value} (${percentage.toStringAsFixed(0)}%)',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: Colors.grey[200],
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceDistribution() {
    final provider = context.read<InventoryProvider>();
    final cardsWithMarketPrice = provider.cards
        .where((c) => c.marketPrice != null)
        .toList();

    if (cardsWithMarketPrice.isEmpty) {
      return const SizedBox.shrink();
    }

    // Definir rangos de precio
    final ranges = {
      'Bajo (<1€)': 0,
      'Medio (1-5€)': 0,
      'Alto (5-20€)': 0,
      'Premium (20-50€)': 0,
      'Ultra (>50€)': 0,
    };

    for (var card in cardsWithMarketPrice) {
      final price = card.marketPrice!;
      final totalValue = price * card.quantity;

      if (price < 1) {
        ranges['Bajo (<1€)'] = ranges['Bajo (<1€)']! + card.quantity;
      } else if (price < 5) {
        ranges['Medio (1-5€)'] = ranges['Medio (1-5€)']! + card.quantity;
      } else if (price < 20) {
        ranges['Alto (5-20€)'] = ranges['Alto (5-20€)']! + card.quantity;
      } else if (price < 50) {
        ranges['Premium (20-50€)'] = ranges['Premium (20-50€)']! + card.quantity;
      } else {
        ranges['Ultra (>50€)'] = ranges['Ultra (>50€)']! + card.quantity;
      }
    }

    // Filtrar rangos vacíos
    final nonEmptyRanges = Map.fromEntries(
      ranges.entries.where((e) => e.value > 0),
    );

    if (nonEmptyRanges.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalCards = nonEmptyRanges.values.fold<int>(0, (sum, val) => sum + val);

    final colors = {
      'Bajo (<1€)': Colors.grey,
      'Medio (1-5€)': Colors.blue,
      'Alto (5-20€)': Colors.orange,
      'Premium (20-50€)': Colors.purple,
      'Ultra (>50€)': Colors.amber,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.money,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Distribución de Precios',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            ...nonEmptyRanges.entries.map((entry) {
              final percentage = (entry.value / totalCards * 100);
              final color = colors[entry.key]!;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              entry.key,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        Text(
                          '${entry.value} cartas (${percentage.toStringAsFixed(0)}%)',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: Colors.grey[200],
                      color: color,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildInsights() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Insights de Colección',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            _InsightRow(
              icon: Icons.stars,
              label: 'Rareza más común',
              value: _analytics['mostCommonRarity'] ?? 'N/A',
            ),
            const Divider(),
            _InsightRow(
              icon: Icons.schedule,
              label: 'Cartas añadidas recientemente',
              value: '${_analytics['recentCards']} cartas',
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryItem({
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
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InsightRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}