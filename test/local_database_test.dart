import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/core/sync/sync_metadata.dart';
import 'package:pokedex_flutter/core/sync/sync_metadata_local_data_source.dart';
import 'package:pokedex_flutter/features/favorites/data/local/favorite_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/data/local/pokemon_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon_type.dart';

void main() {
  test('UPSERT evita duplicados y conserva favoritos', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    try {
      final catalog = PokemonLocalDataSource(db);
      final favorites = FavoriteLocalDataSource(db);
      final sync = SyncMetadataLocalDataSource(db);

      // Creamos un Pokémon para las pruebas.
      final pikachu = Pokemon(
        id: 25,
        nationalDexNumber: 25,
        name: 'pikachu',
        types: [const PokemonType(id: 13, name: 'electric', slot: 1)],
      );

      // Guardamos el mismo Pokémon dos veces.
      await catalog.upsertPokemons([pikachu]);
      await catalog.upsertPokemons([pikachu]);

      final storedPokemon = await catalog.watchCatalog().first;

      // Solo debe existir un Pikachu.
      expect(storedPokemon.length, 1);
      expect(storedPokemon.first.name, 'pikachu');

      // Verificamos su tipo.
      final types = await catalog.watchTypesForPokemon(25).first;

      expect(types.length, 1);
      expect(types.first.name, 'electric');

      // Agregamos a Pikachu a favoritos.
      await favorites.addFavorite(25);
      await favorites.addFavorite(25);

      final storedFavorites = await favorites.watchFavorites().first;

      // No deben existir favoritos duplicados.
      expect(storedFavorites.length, 1);

      // Actualizar el catálogo conserva favoritos.
      await catalog.upsertPokemons([pikachu]);

      final favoritesAfterUpdate = await favorites.watchFavorites().first;

      expect(favoritesAfterUpdate.length, 1);

      // Guardamos metadatos de sincronización.
      await sync.saveMetadata(
        SyncMetadata(
          resourceKey: 'catalog',
          status: SyncStatus.completed,
          lastSuccessAt: DateTime.utc(2026, 11, 4),
        ),
      );

      final metadata = await sync.watchMetadata('catalog').first;

      expect(metadata?.status, SyncStatus.completed);
    } finally {
      await db.close();
    }
  });

  test('SQLite conserva datos después de cerrar y reabrir', () async {
    // Creamos un archivo temporal de SQLite.
    final directory = await Directory.systemTemp.createTemp('pokedex_db_test_');

    final file = File(
      '${directory.path}${Platform.pathSeparator}pokedex.sqlite',
    );

    final firstDb = AppDatabase.forTesting(NativeDatabase(file));

    try {
      // Guardamos a Bulbasaur.
      await PokemonLocalDataSource(firstDb).upsertPokemons([
        Pokemon(
          id: 1,
          nationalDexNumber: 1,
          name: 'bulbasaur',
          types: [const PokemonType(id: 12, name: 'grass', slot: 1)],
        ),
      ]);

      // Lo agregamos a favoritos.
      await FavoriteLocalDataSource(firstDb).addFavorite(1);
    } finally {
      // Cerramos completamente la conexión.
      await firstDb.close();
    }

    // Abrimos nuevamente el mismo archivo.
    final secondDb = AppDatabase.forTesting(NativeDatabase(file));

    try {
      final catalog = await PokemonLocalDataSource(secondDb)
          .watchCatalog()
          .first;

      final favorites = await FavoriteLocalDataSource(secondDb)
          .watchFavorites()
          .first;

      // Los datos deben seguir disponibles.
      expect(catalog.single.name, 'bulbasaur');
      expect(favorites.single.pokemonId, 1);
    } finally {
      await secondDb.close();

      // Limpiamos los archivos de prueba.
      await directory.delete(recursive: true);
    }
  });
}
