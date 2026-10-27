/// Result of requesting persistent browser storage (`navigator.storage.persist`).
enum StoragePersistResult {
  /// Not requested yet (or legacy settings without a recorded result).
  unknown,

  /// Browser granted persistent storage.
  granted,

  /// Browser denied persistent storage.
  denied,

  /// API missing, non-web, or the request threw.
  unsupported,
}
