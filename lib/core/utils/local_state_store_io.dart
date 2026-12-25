import 'dart:convert';
import 'dart:io';

import 'local_state_store.dart';

class _IoLocalStateStore implements LocalStateStore {
  _IoLocalStateStore() {
    _file = _resolveStorageFile();
    _cache = _loadAll();
  }

  File? _file;
  late Map<String, String> _cache;

  static File? _resolveStorageFile() {
    try {
      final env = Platform.environment;
      final sep = Platform.pathSeparator;
      String? dirPath;
      if (Platform.isAndroid) {
        try {
          final filesDir = Directory(
            '${Directory.systemTemp.parent.path}${sep}files',
          );
          if (!filesDir.existsSync()) {
            filesDir.createSync(recursive: true);
          }
          dirPath = '${filesDir.path}${sep}Vocabloom';
        } catch (_) {
          dirPath = null;
        }
      }
      if (dirPath == null) {
        String? baseDir;
        if (Platform.isWindows) {
          baseDir = env['LOCALAPPDATA'] ?? env['APPDATA'] ?? env['USERPROFILE'];
        } else {
          baseDir = env['XDG_DATA_HOME'] ?? env['HOME'];
        }
        dirPath = (baseDir != null && baseDir.isNotEmpty)
            ? '$baseDir${sep}Vocabloom'
            : '${Directory.systemTemp.path}${sep}vocabloom_storage';
      }
      final dir = Directory(dirPath);
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      return File('$dirPath${sep}local_state_v1.json');
    } catch (_) {
      return null;
    }
  }

  Map<String, String> _loadAll() {
    final file = _file;
    if (file == null || !file.existsSync()) return {};
    try {
      final raw = file.readAsStringSync();
      if (raw.trim().isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded.map((k, v) => MapEntry(k, v.toString()));
      }
    } catch (_) {}
    return {};
  }

  void _flush() {
    final file = _file;
    if (file == null) return;
    final encoded = jsonEncode(_cache);
    final tmp = File('${file.path}.tmp');
    try {
      tmp.writeAsStringSync(encoded, flush: true);
      tmp.renameSync(file.path);
    } catch (_) {
      try {
        file.writeAsStringSync(encoded);
      } catch (_) {}
    }
  }

  @override
  String? read(String key) => _cache[key];

  @override
  void write(String key, String value) {
    _cache[key] = value;
    _flush();
  }

  @override
  void remove(String key) {
    _cache.remove(key);
    _flush();
  }
}

LocalStateStore createPlatformStateStore() => _IoLocalStateStore();
