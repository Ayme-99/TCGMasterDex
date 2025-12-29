import 'package:flutter/material.dart';

class SearchScreen extends StatelessWidget {
  final String query;

  const SearchScreen({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Resultados: $query')),
      body: Center(child: Text('Buscando: $query')),
    );
  }
}