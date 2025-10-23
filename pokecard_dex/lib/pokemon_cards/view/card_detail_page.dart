import 'package:flutter/material.dart';
import 'package:pokecard_dex/pokemon_cards/domain/repositories/pokemon_card_repository.dart';
import 'package:pokecard_dex/pokemon_cards/domain/entities/pokemon_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CardDetailPage extends StatelessWidget {
  const CardDetailPage({required this.id, super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<PokemonCardRepository>();
    return FutureBuilder<PokemonCard>(
      future: repo.getCardById(id),
      builder: (context, snapshot) {
        final title = snapshot.data?.name ?? 'Detalle';
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: switch (snapshot.connectionState) {
            ConnectionState.waiting =>
              const Center(child: CircularProgressIndicator()),
            _ => snapshot.hasError
                ? Center(child: Text('Error: ${snapshot.error}'))
                : _buildContent(snapshot.data!),
          },
        );
      },
    );
  }

  Widget _buildContent(PokemonCard card) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Image.network(
            card.imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Center(child: Icon(Icons.error_outline, size: 48)),
          ),
        ),
        const SizedBox(height: 16),
        Text(card.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (card.hp != null) Chip(label: Text('HP ${card.hp}')),
            if (card.supertype != null) Chip(label: Text(card.supertype!)),
            if (card.types.isNotEmpty)
              ...card.types.map((t) => Chip(label: Text(t))),
          ],
        ),
      ],
    );
  }
}
