import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:pokecard_dex/pokemon_cards/domain/entities/pokemon_card.dart';
import 'package:pokecard_dex/pokemon_cards/domain/repositories/pokemon_card_repository.dart';
import 'package:stream_transform/stream_transform.dart';

part 'pokemon_card_event.dart';
part 'pokemon_card_state.dart';

const _throttleDuration = Duration(milliseconds: 120);

EventTransformer<E> throttleDroppable<E>(Duration duration) {
  return (events, mapper) =>
      droppable<E>().call(events.throttle(duration), mapper);
}

class PokemonCardBloc extends Bloc<PokemonCardEvent, PokemonCardState> {
  PokemonCardBloc({required PokemonCardRepository pokemonCardRepository})
      : _repo = pokemonCardRepository,
        super(const PokemonCardState()) {
    on<CardsFetched>(_onCardsFetched,
        transformer: throttleDroppable(_throttleDuration));
    on<CardsRefreshed>(_onCardsRefreshed);
    on<CardsSearched>(_onCardsSearched,
        transformer: throttleDroppable(_throttleDuration));
    on<FilterChanged>(_onFilterChanged);
  }

  final PokemonCardRepository _repo;
  int _page = 1;

  Future<void> _onCardsFetched(
    CardsFetched event,
    Emitter<PokemonCardState> emit,
  ) async {
    if (state.hasReachedMax) return;
    try {
      if (state.status == PokemonCardStatus.initial) {
        final cards = await _repo.getCards(
          page: _page,
          nameQuery: state.query,
          types: state.activeFilters.toList(),
        );
        _page++;
        emit(state.copyWith(
          status: PokemonCardStatus.success,
          cards: cards,
          hasReachedMax: cards.isEmpty,
        ));
        return;
      }

      final cards = await _repo.getCards(
        page: _page,
        nameQuery: state.query,
        types: state.activeFilters.toList(),
      );
      _page++;
      if (cards.isEmpty) {
        emit(state.copyWith(hasReachedMax: true));
      } else {
        emit(state.copyWith(
          status: PokemonCardStatus.success,
          cards: List.of(state.cards)..addAll(cards),
          hasReachedMax: false,
        ));
      }
    } catch (_) {
      emit(state.copyWith(status: PokemonCardStatus.failure));
    }
  }

  Future<void> _onCardsRefreshed(
    CardsRefreshed event,
    Emitter<PokemonCardState> emit,
  ) async {
    try {
      emit(state.copyWith(status: PokemonCardStatus.initial, cards: const []));
      _page = 1;
      final cards = await _repo.getCards(
        page: _page,
        nameQuery: state.query,
        types: state.activeFilters.toList(),
      );
      _page++;
      emit(state.copyWith(
        status: PokemonCardStatus.success,
        cards: cards,
        hasReachedMax: cards.isEmpty,
      ));
    } catch (_) {
      emit(state.copyWith(status: PokemonCardStatus.failure));
    }
  }

  Future<void> _onCardsSearched(
    CardsSearched event,
    Emitter<PokemonCardState> emit,
  ) async {
    emit(state.copyWith(query: event.query));
    add(CardsRefreshed());
  }

  Future<void> _onFilterChanged(
    FilterChanged event,
    Emitter<PokemonCardState> emit,
  ) async {
    emit(state.copyWith(activeFilters: event.newFilters));
    add(CardsRefreshed());
  }
}
