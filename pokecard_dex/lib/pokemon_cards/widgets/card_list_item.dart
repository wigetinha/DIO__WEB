import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pokecard_dex/pokemon_cards/domain/entities/pokemon_card.dart';

class CardListItem extends StatelessWidget {
  const CardListItem({required this.card, super.key});
  final PokemonCard card;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (card.hp != null) 'HP: ${card.hp}',
      if (card.supertype != null) card.supertype!,
      if (card.types.isNotEmpty) 'Tipos: ${card.types.join(', ')}',
    ].join(' • ');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: () => context.push('/card/${card.id}'),
        leading: Image.network(
          card.imageUrl,
          width: 56,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const SizedBox(
              width: 56,
              height: 56,
              child: Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
            );
          },
          errorBuilder: (_, __, ___) => const Icon(Icons.error_outline),
        ),
        title: Text(card.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        dense: true,
      ),
    );
  }
}
