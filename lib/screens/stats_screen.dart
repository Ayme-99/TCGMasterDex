import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tcgmasterdex/config/constants.dart';
import 'package:tcgmasterdex/models/inventory_card.dart';
import '../providers/inventory_provider.dart';
import '../widgets/common/loading_indicator.dart';
import '../widgets/common/empty_state.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Map<String, dynamic>? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStats();
    });
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<InventoryProvider>();
      await provider.loadCards();

      final stats = await provider.getStats();

      print('📊 STATS DEBUG:');
      print('Investment: ${stats['investment']}');
      print('Market Value: ${stats['marketValue']}');
      print('Profit: ${stats['profit']}');

      if (mounted) {
        setState(() {
          _stats = stats;
          _isLoading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStats,
          ),
        ],
      ),
      body: _isLoading
          ? const LoadingIndicator(message: 'Calculando estadísticas...')
          : _stats == null || _stats!['uniqueCards'] == 0
          ? const EmptyState(
        icon: Icons.analytics_outlined,
        title: 'Sin datos',
        message: 'Añade cartas a tu inventario para ver estadísticas',
      )
          : RefreshIndicator(
        onRefresh: _loadStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(UIConstants.defaultPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Resumen general
              _buildSummarySection(),

              const SizedBox(height: UIConstants.largePadding),

              // Inversión
              _buildInvestmentSection(),

              const SizedBox(height: UIConstants.largePadding),


              _buildMarketValueSection(),

              const SizedBox(height: UIConstants.largePadding),

              _buildProfitLossSection(),

              const SizedBox(height: UIConstants.largePadding),

              // Detalles
              _buildDetailsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMarketValueSection() {
    final marketValue = _stats!['marketValue'] as double;
    final profit = _stats!['profit'] as double;
    final hasMarketValue = marketValue > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.trending_up,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Valor de Mercado',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            if (hasMarketValue) ...[
              Center(
                child: Column(
                  children: [
                    Text(
                      '${marketValue.toStringAsFixed(2)}€',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Valor estimado',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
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
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(UIConstants.defaultPadding),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sin datos de mercado',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Las cartas guardadas antes de esta actualización no tienen precio de mercado',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummarySection() {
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
                  'Resumen General',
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
                  child: _StatCard(
                    icon: Icons.style,
                    label: 'Cartas únicas',
                    value: _stats!['uniqueCards'].toString(),
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.layers,
                    label: 'Total cartas',
                    value: _stats!['totalCards'].toString(),
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvestmentSection() {
    final investment = _stats!['investment'] as double;
    final hasInvestment = investment > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.euro,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Inversión',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            if (hasInvestment) ...[
              Center(
                child: Column(
                  children: [
                    Text(
                      '${investment.toStringAsFixed(2)}€',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total invertido',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(UIConstants.defaultPadding),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sin datos de inversión',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Añade precios de compra a tus cartas',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailsSection() {
    final provider = context.read<InventoryProvider>();
    final cardsWithPrice = provider.cards.where((c) => c.purchasePrice != null).toList();

    if (cardsWithPrice.isEmpty) {
      return const SizedBox.shrink();
    }

    // Calcular estadísticas
    cardsWithPrice.sort((a, b) => (b.purchasePrice! * b.quantity).compareTo(a.purchasePrice! * a.quantity));
    final mostExpensive = cardsWithPrice.first;

    cardsWithPrice.sort((a, b) => (a.purchasePrice! * a.quantity).compareTo(b.purchasePrice! * b.quantity));
    final cheapest = cardsWithPrice.first;

    final totalInvestment = _stats!['investment'] as double;
    final avgPrice = totalInvestment / _stats!['totalCards'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.insights,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Detalles',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),
            _DetailRow(
              icon: Icons.analytics,
              label: 'Precio promedio',
              value: '${avgPrice.toStringAsFixed(2)}€',
            ),
            const Divider(),
            _DetailRow(
              icon: Icons.arrow_upward,
              label: 'Carta más cara',
              value: mostExpensive.cardData.name,
              subtitle: '${(mostExpensive.purchasePrice! * mostExpensive.quantity).toStringAsFixed(2)}€',
            ),
            const Divider(),
            _DetailRow(
              icon: Icons.arrow_downward,
              label: 'Carta más barata',
              value: cheapest.cardData.name,
              subtitle: '${(cheapest.purchasePrice! * cheapest.quantity).toStringAsFixed(2)}€',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfitLossSection() {
    final provider = context.read<InventoryProvider>();
    final cardsWithPrices = provider.cards
        .where((c) => c.purchasePrice != null && c.marketPrice != null)
        .toList();

    if (cardsWithPrices.isEmpty) {
      return const SizedBox.shrink();
    }

    // Calcular profit/loss por carta
    final cardProfits = cardsWithPrices.map((card) {
      final investment = card.purchasePrice! * card.quantity;
      final marketValue = card.marketPrice! * card.quantity;
      final profit = marketValue - investment;
      final profitPercentage = (profit / investment * 100);

      return {
        'card': card,
        'profit': profit,
        'percentage': profitPercentage,
      };
    }).toList();

    // Ordenar por profit (mayor a menor)
    cardProfits.sort((a, b) => (b['profit'] as double).compareTo(a['profit'] as double));

    // Top 5 winners y Top 5 losers
    final topWinners = cardProfits.take(5).toList();
    final topLosers = cardProfits.reversed.take(5).toList().reversed.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(UIConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.trending_up,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Top Ganancias/Pérdidas',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: UIConstants.defaultPadding),

            // Top Winners
            Text(
              '🏆 Mayores Ganancias',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            ...topWinners.map((item) {
              final card = item['card'] as InventoryCard;
              final profit = item['profit'] as double;
              final percentage = item['percentage'] as double;

              return _ProfitLossCard(
                cardName: card.cardData.name,
                setName: card.cardData.setName,
                profit: profit,
                percentage: percentage,
                isPositive: true,
              );
            }),

            const SizedBox(height: UIConstants.defaultPadding),
            const Divider(),
            const SizedBox(height: UIConstants.defaultPadding),

            // Top Losers
            Text(
              '📉 Mayores Pérdidas',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 8),
            ...topLosers.map((item) {
              final card = item['card'] as InventoryCard;
              final profit = item['profit'] as double;
              final percentage = item['percentage'] as double;

              return _ProfitLossCard(
                cardName: card.cardData.name,
                setName: card.cardData.setName,
                profit: profit,
                percentage: percentage,
                isPositive: false,
              );
            }),
          ],
        ),
      ),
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
      padding: const EdgeInsets.all(UIConstants.defaultPadding),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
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

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? subtitle;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.subtitle,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfitLossRow extends StatelessWidget {
  final String cardName;
  final double profit;
  final double profitPercent;
  final bool isPositive;

  const _ProfitLossRow({
    required this.cardName,
    required this.profit,
    required this.profitPercent,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? Colors.green : Colors.red;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              cardName,
              style: const TextStyle(fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${profit >= 0 ? '+' : ''}${profit.toStringAsFixed(2)}€',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                '${profitPercent >= 0 ? '+' : ''}${profitPercent.toStringAsFixed(0)}%',
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfitLossCard extends StatelessWidget {
  final String cardName;
  final String setName;
  final double profit;
  final double percentage;
  final bool isPositive;

  const _ProfitLossCard({
    required this.cardName,
    required this.setName,
    required this.profit,
    required this.percentage,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? Colors.green : Colors.red;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(
              isPositive ? Icons.arrow_upward : Icons.arrow_downward,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cardName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    setName,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${profit >= 0 ? '+' : ''}${profit.toStringAsFixed(2)}€',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${percentage >= 0 ? '+' : ''}${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}