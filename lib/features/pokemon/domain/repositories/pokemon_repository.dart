import '../entities/pokemon.dart';

abstract interface class PokemonRepository {
  Stream<List<Pokemon>> watchCatalog({required int limit, required int offset});

  Stream<Pokemon?> watchById(int id);
}
