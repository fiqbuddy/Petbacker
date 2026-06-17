import 'package:shared_preferences/shared_preferences.dart';
import '../models/recording_session.dart';

class SessionStorageService {
  static const _prefix = 'session_';
  static const _indexKey = 'session_index';

  Future<void> save(RecordingSession session) async {
    final prefs = await SharedPreferences.getInstance();

    // Persist the session JSON
    await prefs.setString('$_prefix${session.id}', session.toJsonString());

    // Update the ordered index
    final index = await _loadIndex(prefs);
    if (!index.contains(session.id)) {
      index.insert(0, session.id); // newest first
      await prefs.setStringList(_indexKey, index);
    }
  }

  Future<RecordingSession?> load(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$id');
    if (raw == null) return null;
    return RecordingSession.fromJsonString(raw);
  }

  Future<List<RecordingSession>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final index = await _loadIndex(prefs);
    final sessions = <RecordingSession>[];

    for (final id in index) {
      final raw = prefs.getString('$_prefix$id');
      if (raw != null) {
        try {
          sessions.add(RecordingSession.fromJsonString(raw));
        } catch (_) {}
      }
    }
    return sessions;
  }

  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$id');

    final index = await _loadIndex(prefs);
    index.remove(id);
    await prefs.setStringList(_indexKey, index);
  }

  Future<List<String>> _loadIndex(SharedPreferences prefs) async =>
      List<String>.from(prefs.getStringList(_indexKey) ?? []);
}
