import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/core/sync/sync_metadata.dart';
import 'package:pokedex_flutter/core/sync/sync_metadata_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/data/local/pokemon_local_data_source.dart';
import 'package:pokedex_flutter/features/pokemon/data/remote/pokemon_remote_data_source.dart';

class CatalogSyncService {
  static const String resourceKey = 'catalog';
  static const int pageSize = 20;

  final AppDatabase db;
  final PokemonRemoteDataSource remote;
  final PokemonLocalDataSource local;
  final SyncMetadataLocalDataSource metadata;

  Future<int>? _currentSync;

  CatalogSyncService({
    required this.db,
    required this.remote,
    required this.local,
    required this.metadata,
  });

  // Sincroniza la siguiente página disponible.
  Future<int> syncNextPage() {
    // Evita iniciar dos descargas simultáneas.
    if (_currentSync != null) {
      return _currentSync!;
    }

    return _currentSync = _runSync();
  }

  Future<int> _runSync() async {
    try {
      return await _performSync();
    } finally {
      _currentSync = null;
    }
  }

  Future<int> _performSync() async {
    // 1. Consultar el progreso guardado.
    final previous = await metadata.watchMetadata(resourceKey).first;

    if (previous?.status == SyncStatus.exhausted) {
      return 0;
    }

    final marker = previous?.paginationMarker;
    final offset = marker == null ? 0 : int.tryParse(marker);

    if (offset == null || offset < 0) {
      throw const FormatException('El marcador de paginación no es válido');
    }

    // 2. Indicar que comenzó una sincronización.
    await metadata.saveMetadata(
      SyncMetadata(
        resourceKey: resourceKey,
        status: SyncStatus.syncing,
        paginationMarker: offset.toString(),
        lastSuccessAt: previous?.lastSuccessAt,
      ),
    );

    try {
      // 3. Descargar la siguiente página desde GraphQL.
      final pokemons = await remote.fetchPage(limit: pageSize, offset: offset);

      // 4. Guardar datos y progreso en una transacción.
      await db.transaction(() async {
        await local.upsertPokemons(pokemons);

        await metadata.saveMetadata(
          SyncMetadata(
            resourceKey: resourceKey,
            status: pokemons.length < pageSize
                ? SyncStatus.exhausted
                : SyncStatus.completed,
            paginationMarker: (offset + pokemons.length).toString(),
            lastSuccessAt: DateTime.now().toUtc(),
          ),
        );
      });

      // Devuelve cuántos Pokémon recibió la página.
      return pokemons.length;
    } catch (_) {
      // Conservamos el offset anterior para poder reintentar.
      await metadata.saveMetadata(
        SyncMetadata(
          resourceKey: resourceKey,
          status: SyncStatus.failed,
          paginationMarker: offset.toString(),
          lastSuccessAt: previous?.lastSuccessAt,
        ),
      );

      rethrow;
    }
  }
}
