import 'package:pokedex_flutter/core/network/graphql_client.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon.dart';
import 'package:pokedex_flutter/features/pokemon/domain/entities/pokemon_type.dart';

class PokemonRemoteDataSource {
  final GraphqlClient client;

  PokemonRemoteDataSource(this.client);

  static const String _catalogQuery = r'''
    query ObtenerPokemons($limit: Int!, $offset: Int!) {
      pokemon(
        limit: $limit
        offset: $offset
        order_by: {id: asc}
      ) {
        id
        pokemonspecy {
          id
        }
        name
        pokemontypes(order_by: {slot: asc}) {
          slot
          type {
            id
            name
          }
        }
      }
    }
  ''';

  Future<List<Pokemon>> fetchPage({
    required int limit,
    required int offset,
  }) async {
    if (limit <= 0 || offset < 0) {
      throw ArgumentError('limit debe ser mayor que 0 y offset no negativo');
    }

    final data = await client.query(
      _catalogQuery,
      variables: {'limit': limit, 'offset': offset},
    );

    final results = data['pokemon'];

    if (results is! List) {
      throw const FormatException('El catálogo recibido no es válido');
    }

    return results.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Se recibió un Pokémon inválido');
      }

      final id = item['id'] as int;
      final species = item['pokemonspecy'] as Map<String, dynamic>;
      final speciesId = species['id'] as int;
      final name = item['name'] as String;

      final rawTypes = item['pokemontypes'];

      if (rawTypes is! List) {
        throw const FormatException('Los tipos del Pokémon no son válidos');
      }

      final types = rawTypes.map((entry) {
        final link = entry as Map<String, dynamic>;
        final type = link['type'] as Map<String, dynamic>;

        return PokemonType(
          id: type['id'] as int,
          name: type['name'] as String,
          slot: link['slot'] as int,
        );
      }).toList();

      return Pokemon(
        id: id,
        nationalDexNumber: speciesId,
        name: name,
        artworkUrl:
            'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$id.png',
        spriteUrl:
            'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/$id.png',
        types: types,
      );
    }).toList();
  }
}
