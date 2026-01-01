import 'package:flutter/material.dart';
import 'package:tcgmasterdex/config/constants.dart';

class SortBottomSheet<T extends Enum> extends StatelessWidget {
  final T currentSort;
  final List<T> options;
  final String Function(T) getLabel;
  final Function(T) onSelected;

  const SortBottomSheet({
    super.key,
    required this.currentSort,
    required this.options,
    required this.getLabel,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.all(UIConstants.defaultPadding),
          child: Text(
            'Ordenar por',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        ...options.map((option) => ListTile(
          leading: Icon(
            currentSort == option ? Icons.check : Icons.sort,
            color: currentSort == option
                ? Theme.of(context).colorScheme.primary
                : null,
          ),
          title: Text(getLabel(option)),
          selected: currentSort == option,
          onTap: () {
            onSelected(option);
            Navigator.pop(context);
          },
        )),
        const SizedBox(height: UIConstants.defaultPadding),
      ],
    );
  }
}