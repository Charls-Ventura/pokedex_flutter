import 'package:pokedex_flutter/features/pokemon/data/local/pokemon_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/pokemon/domain/repositories/pokemon_repository.dart';

// Conecta las consultas locales con el contrato del dominio.
class PokemonLocalRepository implements PokemonRepository {
  final PokemonLocalDataSource local;

  PokemonLocalRepository(this.local);

  @override
  Stream<List<Pokemon>> watchCatalog({
    required int limit,
    required int offset,
  }) {
    return local.watchCatalogEntities(
      limit: limit,
      offset: offset,
    );
  }

  @override
  Stream<Pokemon?> watchById(int id) {
    return local.watchPokemonEntityById(id);
  }
}
