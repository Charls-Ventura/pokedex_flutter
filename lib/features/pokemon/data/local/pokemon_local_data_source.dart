import 'package:drift/drift.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon_type.dart';

class PokemonLocalDataSource {
  final AppDatabase db;

  PokemonLocalDataSource(this.db);

  // Observa una página de Pokémon de la base local.
  Stream<List<PokemonRow>> watchCatalog({int limit = 20, int offset = 0}) {
    final query = db.select(db.pokemons)
      ..orderBy([(p) => OrderingTerm(expression: p.nationalDexNumber)])
      ..limit(limit, offset: offset);

    return query.watch();
  }

  // Observa un Pokémon específico por su ID.
  Stream<PokemonRow?> watchById(int id) {
    final query = db.select(db.pokemons)..where((p) => p.id.equals(id));

    return query.watchSingleOrNull();
  }

  // Consulta los tipos asociados a un Pokémon.
  Stream<List<PokemonType>> watchTypesForPokemon(int pokemonId) {
    final links = db.pokemonTypeLinks;
    final types = db.pokemonTypes;

    final query =
        db.select(links).join([
            innerJoin(types, types.id.equalsExp(links.typeId)),
          ])
          ..where(links.pokemonId.equals(pokemonId))
          ..orderBy([OrderingTerm(expression: links.slot)]);

    return query.watch().map((rows) {
      return rows.map((row) {
        final typeRow = row.readTable(types);
        final linkRow = row.readTable(links);

        return PokemonType(
          id: typeRow.id,
          name: typeRow.name,
          slot: linkRow.slot,
        );
      }).toList();
    });
  }

  // Inserta o actualiza Pokémon sin duplicados.
  Future<void> upsertPokemons(List<Pokemon> pokemons) async {
    await db.transaction(() async {
      for (final pokemon in pokemons) {
        await db
            .into(db.pokemons)
            .insertOnConflictUpdate(
              PokemonsCompanion.insert(
                id: Value(pokemon.id),
                nationalDexNumber: pokemon.nationalDexNumber,
                name: pokemon.name,
                artworkUrl: Value(pokemon.artworkUrl),
                spriteUrl: Value(pokemon.spriteUrl),
                updatedAt: Value(pokemon.updatedAt),
              ),
            );

        // Elimina relaciones de tipos antiguas.
        await (db.delete(
          db.pokemonTypeLinks,
        )..where((link) => link.pokemonId.equals(pokemon.id))).go();

        // Guarda los tipos actualizados.
        for (final type in pokemon.types) {
          await db
              .into(db.pokemonTypes)
              .insertOnConflictUpdate(
                PokemonTypesCompanion.insert(
                  id: Value(type.id),
                  name: type.name,
                ),
              );

          await db
              .into(db.pokemonTypeLinks)
              .insert(
                PokemonTypeLinksCompanion.insert(
                  pokemonId: pokemon.id,
                  typeId: type.id,
                  slot: type.slot,
                ),
              );
        }
      }
    });
  }
}
