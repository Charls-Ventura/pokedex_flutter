import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// Tabla principal del catálogo.
@DataClassName('PokemonRow')
@TableIndex(name: 'idx_pokemon_name', columns: {#name})
@TableIndex(name: 'idx_pokemon_number', columns: {#nationalDexNumber})
class Pokemons extends Table {
  IntColumn get id => integer()();
  IntColumn get nationalDexNumber => integer()();
  TextColumn get name => text()();
  TextColumn get artworkUrl => text().nullable()();
  TextColumn get spriteUrl => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// Tipos disponibles, como Fire, Water y Grass.
@DataClassName('PokemonTypeRow')
class PokemonTypes extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {id};
}

// Relación entre Pokémon y tipos.
class PokemonTypeLinks extends Table {
  IntColumn get pokemonId => integer().references(Pokemons, #id)();

  IntColumn get typeId => integer().references(PokemonTypes, #id)();

  IntColumn get slot => integer()();

  @override
  Set<Column> get primaryKey => {pokemonId, typeId};
}

// Favoritos guardados por el usuario.
class Favorites extends Table {
  IntColumn get pokemonId => integer().references(Pokemons, #id)();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {pokemonId};
}

// Información sobre sincronizaciones.
class SyncRecords extends Table {
  TextColumn get resourceKey => text()();
  DateTimeColumn get lastSuccessAt => dateTime().nullable()();

  TextColumn get status => text()();
  TextColumn get paginationMarker => text().nullable()();

  @override
  Set<Column> get primaryKey => {resourceKey};
}

@DriftDatabase(
  tables: [Pokemons, PokemonTypes, PokemonTypeLinks, Favorites, SyncRecords],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'pokedex_flutter'));

  // Permite usar otra base durante las pruebas.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;
}
