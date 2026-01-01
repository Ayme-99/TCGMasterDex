import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tcgmasterdex/config/constants.dart';
import '../models/inventory_card.dart';
import '../providers/inventory_provider.dart';

class EditCardScreen extends StatefulWidget {
  final InventoryCard inventoryCard;

  const EditCardScreen({super.key, required this.inventoryCard});

  @override
  State<EditCardScreen> createState() => _EditCardScreenState();
}

class _EditCardScreenState extends State<EditCardScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _purchasePriceController;
  late TextEditingController _quantityController;
  late TextEditingController _notesController;
  DateTime? _selectedDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _purchasePriceController = TextEditingController(
      text: widget.inventoryCard.purchasePrice?.toString() ?? '',
    );
    _quantityController = TextEditingController(
      text: widget.inventoryCard.quantity.toString(),
    );
    _notesController = TextEditingController(
      text: widget.inventoryCard.notes ?? '',
    );
    _selectedDate = widget.inventoryCard.purchaseDate;
  }

  @override
  void dispose() {
    _purchasePriceController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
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

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final provider = context.read<InventoryProvider>();

      final purchasePrice = _purchasePriceController.text.isNotEmpty
          ? double.tryParse(_purchasePriceController.text.replaceAll(',', '.'))
          : null;

      final quantity = int.tryParse(_quantityController.text) ?? 1;

      await provider.updateCard(
        id: widget.inventoryCard.id,
        purchasePrice: purchasePrice,
        purchaseDate: _selectedDate,
        quantity: quantity,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Carta actualizada'),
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

  @override
  Widget build(BuildContext context) {
    final card = widget.inventoryCard.cardData;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar carta'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen y nombre
            Container(
              padding: const EdgeInsets.all(UIConstants.defaultPadding),
              color: Theme.of(context).colorScheme.surfaceVariant,
              child: Row(
                children: [
                  CachedNetworkImage(
                    imageUrl: card.imageUrl,
                    height: 120,
                    fit: BoxFit.contain,
                    placeholder: (context, url) =>
                    const SizedBox(
                      height: 120,
                      width: 80,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) =>
                    const SizedBox(
                      height: 120,
                      width: 80,
                      child: Center(child: Icon(Icons.broken_image)),
                    ),
                  ),
                  const SizedBox(width: UIConstants.defaultPadding),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card.name,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${card.setName} #${card.number}',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Formulario
            Padding(
              padding: const EdgeInsets.all(UIConstants.defaultPadding),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Información de inventario',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: UIConstants.defaultPadding),

                    // Precio de compra
                    TextFormField(
                      controller: _purchasePriceController,
                      decoration: const InputDecoration(
                        labelText: 'Precio de compra (€)',
                        hintText: '0.00',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.euro),
                        helperText: 'Opcional',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),

                    const SizedBox(height: UIConstants.defaultPadding),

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

                    const SizedBox(height: UIConstants.defaultPadding),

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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _selectedDate == null
                                  ? 'Sin fecha'
                                  : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                            ),
                            if (_selectedDate != null)
                              IconButton(
                                icon: const Icon(Icons.clear, size: 20),
                                onPressed: () {
                                  setState(() => _selectedDate = null);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: UIConstants.defaultPadding),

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

                    const SizedBox(height: UIConstants.largePadding),

                    // Botones
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isLoading ? null : () => Navigator.pop(context),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: UIConstants.defaultPadding),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _saveChanges,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Text('Guardar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}