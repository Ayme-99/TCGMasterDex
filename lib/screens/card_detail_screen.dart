import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tcgmasterdex/widgets/pokemon_card.dart';
import '../services/tcgdex_service.dart';
import '../providers/inventory_provider.dart';

class CardDetailScreen extends StatefulWidget {
  final PokemonCard card;

  const CardDetailScreen({super.key, required this.card});

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _purchasePriceController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _notesController = TextEditingController();
  Map<String, dynamic>? _cardDetails;
  DateTime? _selectedDate;
  bool _isInInventory = false;
  bool _isLoading = false;
  bool _loadingDetails = false;

  @override
  void initState() {
    super.initState();
    _checkIfInInventory();
    _loadCardDetails();
  }

  @override
  void dispose() {
    _purchasePriceController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadCardDetails() async {
    setState(() => _loadingDetails = true);

    try {
      final service = TCGDexService();
      final details = await service.getCardDetails(widget.card.id);

      if (mounted) {
        setState(() {
          _cardDetails = details;
          _loadingDetails = false;
        });
      }
    } catch (e) {
      print('Error cargando detalles: $e');
      if (mounted) {
        setState(() => _loadingDetails = false);
      }
    }
  }

  Future<void> _checkIfInInventory() async {
    final provider = context.read<InventoryProvider>();
    final inInventory = await provider.hasCard(widget.card.id);
    if (mounted) {
      setState(() {
        _isInInventory = inInventory;
      });
    }
  }

  Future<void> _addToInventory() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final provider = context.read<InventoryProvider>();

      final purchasePrice = _purchasePriceController.text.isNotEmpty
          ? double.tryParse(_purchasePriceController.text.replaceAll(',', '.'))
          : null;

      final quantity = int.tryParse(_quantityController.text) ?? 1;

      // Extraer precio de mercado de _cardDetails si existe
      double? marketPrice;
      if (_cardDetails != null && _cardDetails!['pricing'] != null) {
        final pricing = _cardDetails!['pricing'];
        if (pricing['cardmarket'] != null) {
          marketPrice = pricing['cardmarket']['trend']?.toDouble();
        }
      }

      await provider.addCard(
        card: widget.card,
        purchasePrice: purchasePrice,
        marketPrice: marketPrice,
        purchaseDate: _selectedDate,
        quantity: quantity,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      if (mounted) {
        setState(() {
          _isInInventory = true;
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.card.name} añadida al inventario'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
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

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.card.name),
        actions: [
          if (_isInInventory)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Chip(
                label: const Text('En inventario'),
                backgroundColor: Colors.green.withOpacity(0.2),
                avatar: const Icon(Icons.check, size: 16, color: Colors.green),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen de la carta
            Center(
              child: Hero(
                tag: widget.card.id,
                child: CachedNetworkImage(
                  imageUrl: widget.card.imageUrl,
                  height: 500,
                  fit: BoxFit.contain,
                  placeholder: (context, url) =>
                  const SizedBox(
                    height: 500,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) =>
                  const SizedBox(
                    height: 500,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 100, color: Colors.grey),
                          SizedBox(height: 16),
                          Text('Imagen no disponible'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nombre
                  Text(
                    widget.card.name,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Número e ID
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '#${widget.card.number}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'ID: ${widget.card.id}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Detalles de la carta
                  if (_loadingDetails)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (_cardDetails != null) ...[
                    const Divider(),
                    const SizedBox(height: 16),
                    Text(
                      'Información de la carta',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Set
                    if (_cardDetails!['set'] != null)
                      _InfoRow(
                        label: 'Set',
                        value: _cardDetails!['set']['name'] ?? 'Unknown',
                      ),

                    // HP
                    if (_cardDetails!['hp'] != null)
                      _InfoRow(
                        label: 'HP',
                        value: _cardDetails!['hp'].toString(),
                      ),

                    // Tipos
                    if (_cardDetails!['types'] != null && (_cardDetails!['types'] as List).isNotEmpty)
                      _InfoRow(
                        label: 'Tipos',
                        value: (_cardDetails!['types'] as List).join(', '),
                      ),

                    // Rareza
                    if (_cardDetails!['rarity'] != null)
                      _InfoRow(
                        label: 'Rareza',
                        value: _cardDetails!['rarity'],
                      ),

                    // Ilustrador
                    if (_cardDetails!['illustrator'] != null)
                      _InfoRow(
                        label: 'Ilustrador',
                        value: _cardDetails!['illustrator'],
                      ),

                    // Precio
                    if (_cardDetails!['pricing'] != null) ...[
                      const SizedBox(height: 8),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text(
                        'Precio de mercado estimado',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_cardDetails!['pricing']['cardmarket'] != null)
                        _InfoRow(
                          label: 'Cardmarket',
                          value: '${_cardDetails!['pricing']['cardmarket']['trend']?.toStringAsFixed(2) ?? '?'}€',
                        ),
                    ],

                    const SizedBox(height: 16),
                  ],

                  const SizedBox(height: 24),

                  // Formulario para añadir al inventario
                  if (!_isInInventory) ...[
                    const Divider(),
                    const SizedBox(height: 16),
                    Text(
                      'Añadir al inventario',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Precio de compra
                          TextFormField(
                            controller: _purchasePriceController,
                            decoration: const InputDecoration(
                              labelText: 'Precio de compra (€)',
                              hintText: '0.00',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.euro),
                              helperText: 'Opcional - Déjalo vacío si no lo sabes',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),

                          const SizedBox(height: 16),

                          // Cantidad
                          TextFormField(
                            controller: _quantityController,
                            decoration: const InputDecoration(
                              labelText: 'Cantidad',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.numbers),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Introduce una cantidad';
                              }
                              final number = int.tryParse(value);
                              if (number == null || number < 1) {
                                return 'Cantidad debe ser al menos 1';
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          // Fecha de compra
                          InkWell(
                            onTap: _selectDate,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Fecha de compra',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.calendar_today),
                                helperText: 'Opcional',
                              ),
                              child: Text(
                                _selectedDate == null
                                    ? 'Seleccionar fecha'
                                    : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Notas
                          TextFormField(
                            controller: _notesController,
                            decoration: const InputDecoration(
                              labelText: 'Notas',
                              hintText: 'Estado, edición, idioma, etc.',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.note),
                              helperText: 'Opcional',
                            ),
                            maxLines: 3,
                          ),

                          const SizedBox(height: 24),

                          // Botón añadir
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : _addToInventory,
                              icon: _isLoading
                                  ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Icon(Icons.add),
                              label: Text(_isLoading ? 'Añadiendo...' : 'Añadir al inventario'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Ya está en inventario
                    const Divider(),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green, size: 32),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ya tienes esta carta',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Puedes verla en "Mis Colecciones"',
                                  style: TextStyle(color: Colors.grey[700]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}