import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokecard_dex/pokemon_cards/bloc/pokemon_card_bloc.dart';
import 'package:pokecard_dex/pokemon_cards/widgets/bottom_loader.dart';
import 'package:pokecard_dex/pokemon_cards/widgets/card_list_item.dart';

class CardsView extends StatefulWidget {
  const CardsView({super.key});
  @override
  State<CardsView> createState() => _CardsViewState();
}

class _CardsViewState extends State<CardsView> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  bool _searchMode = false;
  Timer? _debounce;

  static const _typeOptions = <String, String>{
    // clave API -> etiqueta visible
    'fire': 'Fuego',
    'water': 'Agua',
    'grass': 'Planta',
    'electric': 'Eléctrico',
    'psychic': 'Psíquico',
    'fighting': 'Lucha',
    'darkness': 'Siniestro',
    'metal': 'Metal',
    'dragon': 'Dragón',
    'fairy': 'Hada',
    'colorless': 'Incoloro',
  };

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PokemonCardBloc, PokemonCardState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: _searchMode
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nombre...',
                      border: InputBorder.none,
                    ),
                    onChanged: _onSearchChanged,
                  )
                : const Text('PokéCard Dex'),
            actions: [
              IconButton(
                icon: Icon(_searchMode ? Icons.close : Icons.search),
                onPressed: () {
                  setState(() {
                    _searchMode = !_searchMode;
                    if (!_searchMode) {
                      _searchController.clear();
                      context
                          .read<PokemonCardBloc>()
                          .add(const CardsSearched(''));
                    }
                  });
                },
              ),
            ],
          ),
          drawer: _buildFilterDrawer(state),
          body: _buildBody(state),
        );
      },
    );
  }

  Widget _buildFilterDrawer(PokemonCardState state) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            const ListTile(
              title: Text('Filtrar por tipos'),
              subtitle: Text('Selecciona uno o varios'),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                children: _typeOptions.entries.map((e) {
                  final key = e.key;
                  final label = e.value;
                  final selected = state.activeFilters.contains(key);
                  return CheckboxListTile(
                    value: selected,
                    onChanged: (v) {
                      final current = Set<String>.from(state.activeFilters);
                      if (v == true) {
                        current.add(key);
                      } else {
                        current.remove(key);
                      }
                      context
                          .read<PokemonCardBloc>()
                          .add(FilterChanged(current));
                    },
                    title: Text(label),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context
                          .read<PokemonCardBloc>()
                          .add(const FilterChanged(<String>{})),
                      icon: const Icon(Icons.clear_all),
                      label: const Text('Limpiar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.check),
                      label: const Text('Aplicar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(PokemonCardState state) {
    switch (state.status) {
      case PokemonCardStatus.failure:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Fallo al obtener las cartas'),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () =>
                    context.read<PokemonCardBloc>().add(CardsRefreshed()),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        );
      case PokemonCardStatus.initial:
        return const Center(child: CircularProgressIndicator());
      case PokemonCardStatus.success:
        if (state.cards.isEmpty) {
          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView(
              controller: _scrollController,
              children: const [
                SizedBox(height: 180),
                Center(child: Text('No se encontraron cartas')),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: _onRefresh,
          child: ListView.builder(
            controller: _scrollController,
            itemCount: state.hasReachedMax
                ? state.cards.length
                : state.cards.length + 1,
            itemBuilder: (context, index) {
              if (index >= state.cards.length) {
                return const BottomLoader();
              }
              return CardListItem(card: state.cards[index]);
            },
          ),
        );
    }
  }

  Future<void> _onRefresh() async {
    // Suficiente para el indicador (el BLoC hará el fetch real)
    context.read<PokemonCardBloc>().add(CardsRefreshed());
    await Future<void>.delayed(const Duration(milliseconds: 600));
  }

  void _onScroll() {
    if (_isNearBottom) {
      context.read<PokemonCardBloc>().add(CardsFetched());
    }
  }

  bool get _isNearBottom {
    if (!_scrollController.hasClients) return false;
    final max = _scrollController.position.maxScrollExtent;
    final current = _scrollController.position.pixels;
    return current >= (max * 0.9);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      context.read<PokemonCardBloc>().add(CardsSearched(value));
    });
  }
}
