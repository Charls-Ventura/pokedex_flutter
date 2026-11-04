import '../entities/favorite.dart';

abstract interface class FavoriteRepository {
  Stream<List<Favorite>> watchFavorites();

  Future<void> addFavorite(int pokemonId);

  Future<void> removeFavorite(int pokemonId);
}
