import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tcgmasterdex/providers/inventory_provider.dart';
import 'package:tcgmasterdex/widgets/pokemon_card.dart';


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
  DateTime? _selectedDate;
  bool _isInInventory = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkIfInInventory();
  }

  @override
  void dispose() {
    _purchasePriceController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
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

      await provider.addCard(
        card: widget.card,
        purchasePrice: purchasePrice,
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
                  height: 400,
                  fit: BoxFit.contain,
                  placeholder: (context, url) =>
                  const Center(child: CircularProgressIndicator()),
                  errorWidget: (context, url, error) =>
                  const Icon(Icons.broken_image, size: 100),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nombre y set
                  Text(
                    widget.card.name,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.card.setName} • #${widget.card.number}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Información básica
                  _InfoRow(
                    label: 'Tipo',
                    value: widget.card.supertype ?? 'N/A',
                  ),
                  if (widget.card.types != null)
                    _InfoRow(
                      label: 'Tipos',
                      value: widget.card.types!.join(', '),
                    ),
                  if (widget.card.hp != null)
                    _InfoRow(
                      label: 'HP',
                      value: widget.card.hp!,
                    ),
                  if (widget.card.rarity != null)
                    _InfoRow(
                      label: 'Rareza',
                      value: widget.card.rarity!,
                    ),
                  if (widget.card.artist != null)
                    _InfoRow(
                      label: 'Artista',
                      value: widget.card.artist!,
                    ),

                  const SizedBox(height: 16),

                  // Precios
                  if (widget.card.marketPrice != null || widget.card.tcgPlayerPrice != null) ...[
                    const Divider(),
                    Text(
                      'Precios de mercado',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (widget.card.marketPrice != null)
                      _InfoRow(
                        label: 'Cardmarket',
                        value: '${widget.card.marketPrice!.toStringAsFixed(2)}€',
                      ),
                    if (widget.card.tcgPlayerPrice != null)
                      _InfoRow(
                        label: 'TCGPlayer',
                        value: '\$${widget.card.tcgPlayerPrice!.toStringAsFixed(2)}',
                      ),
                  ],

                  const SizedBox(height: 24),

                  // Formulario para añadir al inventario
                  if (!_isInInventory) ...[
                    const Divider(),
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
                              ),
                              child: Text(
                                _selectedDate == null
                                    ? 'Seleccionar fecha (opcional)'
                                    : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Notas
                          TextFormField(
                            controller: _notesController,
                            decoration: const InputDecoration(
                              labelText: 'Notas (opcional)',
                              hintText: 'Estado, edición, etc.',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.note),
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
          Expanded(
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