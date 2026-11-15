
import 'package:pokedex_flutter/features/favorites/data/local/favorite_local_data_source.dart';
import 'package:pokedex_flutter/features/favorites/domain/entities/favorite.dart';
import 'package:pokedex_flutter/features/favorites/domain/repositories/favorite_repository.dart';

class FavoriteLocalRepository implements FavoriteRepository {
  final FavoriteLocalDataSource local;

  FavoriteLocalRepository(this.local);

  @override
  Stream<List<Favorite>> watchFavorites() =>
      local.watchFavorites();

  @override
  Future<void> addFavorite(int pokemonId) =>
      local.addFavorite(pokemonId);

  @override
  Future<void> removeFavorite(int pokemonId) =>
      local.removeFavorite(pokemonId);
}
