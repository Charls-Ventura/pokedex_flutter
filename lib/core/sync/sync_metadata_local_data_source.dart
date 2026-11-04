import 'package:drift/drift.dart';
import 'package:pokedex_flutter/core/database/app_database.dart';
import 'package:pokedex_flutter/core/sync/sync_metadata.dart';

class SyncMetadataLocalDataSource {
  final AppDatabase db;

  SyncMetadataLocalDataSource(this.db);

  // Observa los metadatos de un recurso.
  Stream<SyncMetadata?> watchMetadata(String resourceKey) {
    final query = db.select(db.syncRecords)
      ..where((record) => record.resourceKey.equals(resourceKey));

    return query.watchSingleOrNull().map((row) {
      if (row == null) return null;

      return SyncMetadata(
        resourceKey: row.resourceKey,
        lastSuccessAt: row.lastSuccessAt,
        status: SyncStatus.values.byName(row.status),
        paginationMarker: row.paginationMarker,
      );
    });
  }

  // Guarda o actualiza los metadatos.
  Future<void> saveMetadata(SyncMetadata metadata) async {
    await db
        .into(db.syncRecords)
        .insertOnConflictUpdate(
          SyncRecordsCompanion.insert(
            resourceKey: metadata.resourceKey,
            status: metadata.status.name,
            lastSuccessAt: Value(metadata.lastSuccessAt),
            paginationMarker: Value(metadata.paginationMarker),
          ),
        );
  }
}
