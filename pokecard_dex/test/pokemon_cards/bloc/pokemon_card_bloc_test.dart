import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokecard_dex/pokemon_cards/bloc/pokemon_card_bloc.dart';
import 'package:pokecard_dex/pokemon_cards/domain/entities/pokemon_card.dart';
import 'package:pokecard_dex/pokemon_cards/domain/repositories/pokemon_card_repository.dart';

class _MockRepo extends Mock implements PokemonCardRepository {}

void main() {
  late PokemonCardRepository repo;

  setUp(() {
    repo = _MockRepo();
  });

  final page1 = List<PokemonCard>.generate(
    3,
    (i) => PokemonCard(
      id: 'id$i',
      name: 'Poke $i',
      imageUrl: 'https://example.com/$i.png',
      hp: '50',
      supertype: 'Pokémon',
      types: const ['fire'],
    ),
  );

  group('PokemonCardBloc', () {
    blocTest<PokemonCardBloc, PokemonCardState>(
      'emite success con cartas al inicializar y pedir primera página',
      build: () {
        when(() => repo.getCards(
            page: 1,
            pageSize: any(named: 'pageSize'),
            nameQuery: any(named: 'nameQuery'),
            types: any(named: 'types'))).thenAnswer((_) async => page1);
        return PokemonCardBloc(pokemonCardRepository: repo);
      },
      act: (bloc) => bloc.add(CardsFetched()),
      expect: () => [
        isA<PokemonCardState>()
            .having((s) => s.status, 'status', PokemonCardStatus.success)
            .having((s) => s.cards.length, 'len', 3),
      ],
    );

    blocTest<PokemonCardBloc, PokemonCardState>(
      'emite failure cuando repo lanza excepción',
      build: () {
        when(() => repo.getCards(
            page: 1,
            pageSize: any(named: 'pageSize'),
            nameQuery: any(named: 'nameQuery'),
            types: any(named: 'types'))).thenThrow(Exception('net'));
        return PokemonCardBloc(pokemonCardRepository: repo);
      },
      act: (bloc) => bloc.add(CardsFetched()),
      expect: () => [
        isA<PokemonCardState>()
            .having((s) => s.status, 'status', PokemonCardStatus.failure),
      ],
    );
  });
}
