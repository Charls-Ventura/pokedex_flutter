enum SyncStatus { idle, syncing, completed, failed, exhausted }

class SyncMetadata {
  final String resourceKey;
  final DateTime? lastSuccessAt;
  final SyncStatus status;
  final String? paginationMarker;

  const SyncMetadata({
    required this.resourceKey,
    required this.status,
    this.lastSuccessAt,
    this.paginationMarker,
  });
}
