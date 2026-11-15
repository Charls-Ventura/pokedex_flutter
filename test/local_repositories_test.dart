
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/features/favorites/data/local/favorite_local_data_source.dart';
import 'package:pokedex_flutter/features/favorites/data/repositories/favorite_local_repository.dart';
import 'package:pokedex_flutter/features/pokemon/data/local/pokemon_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/data/repositories/pokemon_local_repository.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon_type.dart';

void main() {
  test(
    'El repositorio observa Pokémon completos, paginados y actualizados',
        () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(),
      );

      try {
        final local = PokemonLocalDataSource(db);
        final repository = PokemonLocalRepository(local);

        await local.upsertPokemons([
          Pokemon(
            id: 1,
            nationalDexNumber: 1,
            name: 'bulbasaur',
            types: [
              const PokemonType(
                id: 12,
                name: 'grass',
                slot: 1,
              ),
              const PokemonType(
                id: 4,
                name: 'poison',
                slot: 2,
              ),
            ],
          ),
          Pokemon(
            id: 25,
            nationalDexNumber: 25,
            name: 'pikachu',
            types: [
              const PokemonType(
                id: 13,
                name: 'electric',
                slot: 1,
              ),
            ],
          ),
        ]);

        final page = await repository
            .watchCatalog(limit: 1, offset: 0)
            .first;

        expect(page.length, 1);
        expect(page.single.name, 'bulbasaur');

        expect(
          page.single.types.map((type) => type.name),
          ['grass', 'poison'],
        );

        final nextPage = await repository
            .watchCatalog(limit: 1, offset: 1)
            .first;

        expect(nextPage.single.name, 'pikachu');

        final emissions = repository
            .watchById(1)
            .take(2)
            .toList();

        await Future<void>.delayed(
          const Duration(milliseconds: 20),
        );

        await local.upsertPokemons([
          Pokemon(
            id: 1,
            nationalDexNumber: 1,
            name: 'bulbasaur',
            types: [
              const PokemonType(
                id: 12,
                name: 'grass',
                slot: 1,
              ),
            ],
          ),
        ]);

        final changed = await emissions;

        expect(changed.first!.types.length, 2);
        expect(changed.last!.types.length, 1);
      } finally {
        await db.close();
      }
    },
  );

  test(
    'El repositorio de favoritos conserva operaciones locales',
        () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(),
      );

      try {
        await PokemonLocalDataSource(db).upsertPokemons([
          Pokemon(
            id: 25,
            nationalDexNumber: 25,
            name: 'pikachu',
            types: [],
          ),
        ]);

        final repository = FavoriteLocalRepository(
          FavoriteLocalDataSource(db),
        );

        await repository.addFavorite(25);

        expect(
          (await repository.watchFavorites().first)
              .single
              .pokemonId,
          25,
        );

        await repository.removeFavorite(25);

        expect(
          await repository.watchFavorites().first,
          isEmpty,
        );
      } finally {
        await db.close();
      }
    },
  );
}
