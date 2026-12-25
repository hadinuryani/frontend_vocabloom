import 'package:web/web.dart' as web;

import 'local_state_store.dart';

class _WebLocalStateStore implements LocalStateStore {
  @override
  String? read(String key) {
    try {
      return web.window.localStorage.getItem(key);
    } catch (_) {
      return null;
    }
  }

  @override
  void write(String key, String value) {
    try {
      web.window.localStorage.setItem(key, value);
    } catch (_) {
      // Ignore storage quota or private browsing errors gracefully.
    }
  }

  @override
  void remove(String key) {
    try {
      web.window.localStorage.removeItem(key);
    } catch (_) {}
  }
}

LocalStateStore createPlatformStateStore() => _WebLocalStateStore();
