import 'local_state_store_stub.dart'
    if (dart.library.js_interop) 'local_state_store_web.dart'
    if (dart.library.io) 'local_state_store_io.dart'
    as impl;

/// Pure-Dart key-value persistence interface (zero native plugins).
/// Uses `window.localStorage` on Web and a local JSON file on Desktop/IO platforms.
abstract class LocalStateStore {
  String? read(String key);
  void write(String key, String value);
  void remove(String key);

  factory LocalStateStore.platform() => impl.createPlatformStateStore();
}

/// In-memory store for isolated widget & unit tests.
class MemoryStateStore implements LocalStateStore {
  final Map<String, String> _data = {};

  @override
  String? read(String key) => _data[key];

  @override
  void write(String key, String value) => _data[key] = value;

  @override
  void remove(String key) => _data.remove(key);
}
