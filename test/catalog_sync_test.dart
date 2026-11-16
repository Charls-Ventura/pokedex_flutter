import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/core/network/graphql_client.dart';
import 'package:pokedex_flutter/core/sync/catalog_sync_service.dart';
import 'package:pokedex_flutter/core/sync/sync_metadata.dart';
import 'package:pokedex_flutter/core/sync/sync_metadata_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/data/local/pokemon_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/data/remote/pokemon_remote_data_source.dart';

void main() {
  test('Sincroniza páginas y conserva el progreso ante errores', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    var failSecondPage = true;
    var requestCount = 0;

    final httpClient = MockClient((request) async {
      requestCount++;
      final body = jsonDecode(request.body);
      final variables = body['variables'];

      final offset = variables['offset'] as int;
      final limit = variables['limit'] as int;

      expect(limit, 20);

      // Simulamos un error en la segunda página.
      if (offset == 20 && failSecondPage) {
        failSecondPage = false;
        return http.Response('Error de servidor', 500);
      }

      // Primera página: 20 Pokémon.
      // Segunda página: 1 Pokémon.
      final count = offset == 0
          ? 20
          : offset == 20
          ? 1
          : 0;

      final pokemons = List.generate(count, (index) {
        final id = offset + index + 1;

        return {
          'id': id,
          'name': 'pokemon$id',
          'pokemonspecy': {'id': id},
          'pokemontypes': [
            {
              'slot': 1,
              'type': {'id': 10, 'name': 'fire'},
            },
          ],
        };
      });

      return http.Response(
        jsonEncode({
          'data': {'pokemon': pokemons},
        }),
        200,
      );
    });

    final client = GraphqlClient(client: httpClient);
    final local = PokemonLocalDataSource(db);
    final metadata = SyncMetadataLocalDataSource(db);

    final service = CatalogSyncService(
      db: db,
      remote: PokemonRemoteDataSource(client),
      local: local,
      metadata: metadata,
    );

    try {
      // Primera página.
      final firstCount = await service.syncNextPage();

      expect(firstCount, 20);

      var stored = await local.watchCatalog().first;
      expect(stored.length, 20);

      var progress = await metadata.watchMetadata('catalog').first;

      expect(progress?.paginationMarker, '20');
      expect(progress?.status, SyncStatus.completed);

      // La segunda página falla.
      await expectLater(service.syncNextPage(), throwsException);

      progress = await metadata.watchMetadata('catalog').first;

      // No se debe perder el progreso anterior.
      expect(progress?.paginationMarker, '20');
      expect(progress?.status, SyncStatus.failed);

      stored = await local.watchCatalog(limit: 100).first;

      expect(stored.length, 20);

      // Reintentamos la misma página.
      final secondCount = await service.syncNextPage();

      expect(secondCount, 1);

      stored = await local.watchCatalog(limit: 100).first;

      expect(stored.length, 21);

      progress = await metadata.watchMetadata('catalog').first;

      expect(progress?.paginationMarker, '21');
      expect(progress?.status, SyncStatus.exhausted);

      // No quedan más Pokémon en esta simulación.
      final lastCount = await service.syncNextPage();

      expect(lastCount, 0);

      // Ya llegamos al final del catálogo.
      // No debe realizar más consultas GraphQL.
      final requestsBefore = requestCount;

      final repeatedCount = await service.syncNextPage();

      expect(repeatedCount, 0);
      expect(requestCount, requestsBefore);

      // Simulamos volver a crear el servicio,
      // como ocurriría al abrir nuevamente la aplicación.
      final restartedService = CatalogSyncService(
        db: db,
        remote: PokemonRemoteDataSource(client),
        local: local,
        metadata: metadata,
      );

      final countAfterRestart = await restartedService.syncNextPage();

      expect(countAfterRestart, 0);
      expect(requestCount, requestsBefore);

      stored = await local.watchCatalog(limit: 100).first;

      expect(stored.length, 21);
    } finally {
      client.dispose();
      await db.close();
    }
  });
}
