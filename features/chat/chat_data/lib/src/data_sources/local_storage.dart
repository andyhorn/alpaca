import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:chat_domain/chat_domain.dart' as domain;

/// Persists chat sessions in [SharedPreferences] as a JSON array under one
/// key, upserted by id, so later features (multi-chat) can carry the storage.
class LocalStorage {
  static const String _sessionsKey = 'chat_sessions';

  final SharedPreferences instance;

  LocalStorage(this.instance);

  /// Inserts or updates [session] by id.
  Future<void> saveChatSession(domain.ChatSession session) async {
    final sessions = await loadChatSessions();
    final index = sessions.indexWhere((stored) => stored.id == session.id);
    if (index == -1) {
      sessions.add(session);
    } else {
      sessions[index] = session;
    }
    await instance.setString(_sessionsKey, jsonEncode(sessions));
  }

  Future<domain.ChatSession?> loadChatSession(String sessionId) async {
    final sessions = await loadChatSessions();
    for (final session in sessions) {
      if (session.id == sessionId) return session;
    }
    return null;
  }

  Future<List<domain.ChatSession>> loadChatSessions() async {
    final jsonString = instance.getString(_sessionsKey);
    if (jsonString == null) return [];

    final json = jsonDecode(jsonString);
    return [
      // Early builds stored a single object rather than an array.
      for (final entry in json is List ? json : [json])
        domain.ChatSession.fromJson(entry as Map<String, dynamic>),
    ];
  }

  /// Removes the session with [sessionId], when present.
  Future<void> deleteChatSession(String sessionId) async {
    final sessions = await loadChatSessions();
    final remaining = [
      for (final session in sessions)
        if (session.id != sessionId) session,
    ];
    if (remaining.length == sessions.length) return;
    await instance.setString(_sessionsKey, jsonEncode(remaining));
  }

  /// Removes stored sessions only; other preferences (server URL, selected
  /// model) are untouched.
  Future<void> clearChatSessions() async {
    await instance.remove(_sessionsKey);
  }
}
