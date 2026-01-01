import 'package:flutter/material.dart';
import 'package:tcgmasterdex/config/constants.dart';

class LoadingIndicator extends StatelessWidget {
  final String? message;

  const LoadingIndicator({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: UIConstants.defaultPadding),
            Text(message!),
          ],
        ],
      ),
    );
  }
}