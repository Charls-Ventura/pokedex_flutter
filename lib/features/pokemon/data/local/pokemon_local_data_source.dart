
import 'package:drift/drift.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon_type.dart';

class PokemonLocalDataSource {
  final AppDatabase db;

  PokemonLocalDataSource(this.db);

  // Observa una página de Pokémon de la base local.
  Stream<List<PokemonRow>> watchCatalog({
    int limit = 20,
    int offset = 0,
  }) {
    final query = db.select(db.pokemons)
      ..orderBy([
            (p) => OrderingTerm(expression: p.nationalDexNumber),
      ])
      ..limit(limit, offset: offset);

    return query.watch();
  }

  // Observa un Pokémon específico por su ID.
  Stream<PokemonRow?> watchById(int id) {
    final query = db.select(db.pokemons)
      ..where((p) => p.id.equals(id));

    return query.watchSingleOrNull();
  }

  // Consulta los tipos asociados a un Pokémon.
  Stream<List<PokemonType>> watchTypesForPokemon(int pokemonId) {
    final links = db.pokemonTypeLinks;
    final types = db.pokemonTypes;

    final query = db.select(links).join([
      innerJoin(types, types.id.equalsExp(links.typeId)),
    ])
      ..where(links.pokemonId.equals(pokemonId))
      ..orderBy([
        OrderingTerm(expression: links.slot),
      ]);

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

  // Devuelve Pokémon completos, incluidos sus tipos.
  // LIMIT se aplica a Pokémon, no a las filas de tipos.
  Stream<List<Pokemon>> watchCatalogEntities({
    int limit = 20,
    int offset = 0,
  }) {
    if (limit <= 0 || offset < 0) {
      throw ArgumentError(
        'limit debe ser positivo y offset no negativo',
      );
    }

    return db.customSelect(
      _catalogSql,
      variables: [
        Variable.withInt(limit),
        Variable.withInt(offset),
      ],
      readsFrom: {
        db.pokemons,
        db.pokemonTypeLinks,
        db.pokemonTypes,
      },
    ).watch().map(_mapRowsToPokemon);
  }

  // Observa un Pokémon individual junto con sus tipos.
  Stream<Pokemon?> watchPokemonEntityById(int id) {
    return db.customSelect(
      _singlePokemonSql,
      variables: [
        Variable.withInt(id),
      ],
      readsFrom: {
        db.pokemons,
        db.pokemonTypeLinks,
        db.pokemonTypes,
      },
    ).watch().map((rows) {
      final results = _mapRowsToPokemon(rows);

      return results.isEmpty ? null : results.first;
    });
  }

  static const _catalogSql = '''
    SELECT p.id, p.national_dex_number, p.name, p.artwork_url,
           p.sprite_url, p.updated_at, t.id AS type_id,
           t.name AS type_name, l.slot AS type_slot
    FROM (
      SELECT * FROM pokemons
      ORDER BY national_dex_number, id
      LIMIT ? OFFSET ?
    ) AS p
    LEFT JOIN pokemon_type_links AS l
      ON l.pokemon_id = p.id
    LEFT JOIN pokemon_types AS t
      ON t.id = l.type_id
    ORDER BY p.national_dex_number, p.id, l.slot
  ''';

  static const _singlePokemonSql = '''
    SELECT p.id, p.national_dex_number, p.name, p.artwork_url,
           p.sprite_url, p.updated_at, t.id AS type_id,
           t.name AS type_name, l.slot AS type_slot
    FROM pokemons AS p
    LEFT JOIN pokemon_type_links AS l
      ON l.pokemon_id = p.id
    LEFT JOIN pokemon_types AS t
      ON t.id = l.type_id
    WHERE p.id = ?
    ORDER BY l.slot
  ''';

  List<Pokemon> _mapRowsToPokemon(List<QueryRow> rows) {
    final groupedTypes = <int, List<PokemonType>>{};
    final baseRows = <int, QueryRow>{};

    for (final row in rows) {
      final id = row.read<int>('id');
      baseRows[id] = row;

      final typeId = row.readNullable<int>('type_id');
      final typeName = row.readNullable<String>('type_name');
      final slot = row.readNullable<int>('type_slot');

      if (typeId != null &&
          typeName != null &&
          slot != null) {
        groupedTypes.putIfAbsent(id, () => []).add(
          PokemonType(
            id: typeId,
            name: typeName,
            slot: slot,
          ),
        );
      }
    }

    return baseRows.entries.map((entry) {
      final row = entry.value;

      // Drift interpreta los campos y sus tipos.
      final localRow = db.pokemons.map(row.data);

      return Pokemon(
        id: entry.key,
        nationalDexNumber: localRow.nationalDexNumber,
        name: localRow.name,
        artworkUrl: localRow.artworkUrl,
        spriteUrl: localRow.spriteUrl,
        updatedAt: localRow.updatedAt,
        types: groupedTypes[entry.key] ?? [],
      );
    }).toList();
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

        // Elimina relaciones de tipos anteriores.
        await (db.delete(db.pokemonTypeLinks)
          ..where(
                (link) => link.pokemonId.equals(pokemon.id),
          ))
            .go();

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
