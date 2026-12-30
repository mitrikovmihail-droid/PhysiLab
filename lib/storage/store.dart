import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Локално хранилище ключ → JSON. Данните остават само на устройството.
abstract class Store {
  Object? read(String key);
  Future<void> write(String key, Object? value);
}

class PrefsStore implements Store {
  PrefsStore(this._p);
  final SharedPreferences _p;
  static Future<PrefsStore> open() async => PrefsStore(await SharedPreferences.getInstance());

  @override
  Object? read(String key) {
    final s = _p.getString(key);
    if (s == null) return null;
    try {
      return jsonDecode(s);
    } on FormatException {
      return null; // повреден запис – започва се начисто
    }
  }

  @override
  Future<void> write(String key, Object? value) async {
    try {
      final ok = value == null ? await _p.remove(key) : await _p.setString(key, jsonEncode(value));
      if (!ok) throw StateError('Storage rejected write');
    } catch (_) {
      // SharedPreferences променя кеша преди платформения резултат.
      await _p.reload();
      rethrow;
    }
  }
}

/// Хранилище в паметта – за тестове и като резерва при недостъпен диск.
class MemoryStore implements Store {
  final Map<String, String> data = {};
  @override
  Object? read(String key) => data[key] == null ? null : jsonDecode(data[key]!);
  @override
  Future<void> write(String key, Object? value) async => value == null ? data.remove(key) : data[key] = jsonEncode(value);
}
