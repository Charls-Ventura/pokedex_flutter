import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:pokedex_flutter/core/network/graphql_client.dart';
import 'package:pokedex_flutter/features/pokemon/data/remote/pokemon_remote_data_source.dart';

void main() {
  test('GraphQL transforma correctamente una página', () async {
    final mockClient = MockClient((request) async {
      expect(request.method, 'POST');

      final body = jsonDecode(request.body);
      expect(body['variables']['limit'], 20);
      expect(body['variables']['offset'], 0);

      return http.Response(
        jsonEncode({
          'data': {
            'pokemon': [
              {
                'id': 1,
                'pokemonspecy': {'id': 1},
                'name': 'bulbasaur',
                'pokemontypes': [
                  {
                    'slot': 1,
                    'type': {'id': 12, 'name': 'grass'},
                  },
                  {
                    'slot': 2,
                    'type': {'id': 4, 'name': 'poison'},
                  },
                ],
              },
            ],
          },
        }),
        200,
      );
    });

    final client = GraphqlClient(client: mockClient);
    final remote = PokemonRemoteDataSource(client);

    try {
      final pokemons = await remote.fetchPage(limit: 20, offset: 0);

      expect(pokemons.length, 1);
      expect(pokemons.first.name, 'bulbasaur');
      expect(pokemons.first.nationalDexNumber, 1);
      expect(pokemons.first.types.length, 2);
      expect(pokemons.first.types.first.name, 'grass');
    } finally {
      client.dispose();
    }
  });
}
