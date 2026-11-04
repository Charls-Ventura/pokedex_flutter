import 'package:drift/drift.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/features/favorites/domain/entities/favorite.dart'
    as domain;

class FavoriteLocalDataSource {
  final AppDatabase db;

  FavoriteLocalDataSource(this.db);

  // Observa los favoritos guardados localmente.
  Stream<List<domain.Favorite>> watchFavorites() {
    return db.select(db.favorites).watch().map((rows) {
      return rows.map((row) {
        return domain.Favorite(
          pokemonId: row.pokemonId,
          createdAt: row.createdAt,
        );
      }).toList();
    });
  }

  // Agrega un Pokémon a favoritos.
  Future<void> addFavorite(int pokemonId) async {
    await db
        .into(db.favorites)
        .insert(
          FavoritesCompanion.insert(
            pokemonId: Value(pokemonId),
            createdAt: DateTime.now(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  // Elimina un Pokémon de favoritos.
  Future<void> removeFavorite(int pokemonId) async {
    await (db.delete(
      db.favorites,
    )..where((favorite) => favorite.pokemonId.equals(pokemonId))).go();
  }
}
