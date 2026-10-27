import '../../features/settings/models/storage_persist_result.dart';

/// Non-web (VM / native): Storage Persist API is unavailable.
Future<StoragePersistResult> bridgeRequestPersistence() async =>
    StoragePersistResult.unsupported;
