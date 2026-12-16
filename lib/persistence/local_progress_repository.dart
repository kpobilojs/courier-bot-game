import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'progress_repository.dart';
import 'progress_state.dart';

class LocalProgressRepository implements ProgressRepository {
  LocalProgressRepository(this._preferences);

  static const _storageKey = 'courier_bot_progress_v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<ProgressState> load() async {
    try {
      final source = await _preferences.getString(_storageKey);
      if (source == null) {
        return ProgressState.empty();
      }

      final decoded = jsonDecode(source);
      if (decoded is! Map) {
        return ProgressState.empty();
      }
      return ProgressState.fromJson(decoded.cast<String, Object?>());
    } catch (_) {
      return ProgressState.empty();
    }
  }

  @override
  Future<void> save(ProgressState progress) async {
    await _preferences.setString(_storageKey, jsonEncode(progress.toJson()));
  }
}
