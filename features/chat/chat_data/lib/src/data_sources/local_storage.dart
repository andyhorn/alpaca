import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:chat_domain/chat_domain.dart' as domain;

class LocalStorage {
  static const String _sessionsKey = 'chat_sessions';

  final SharedPreferences instance;

  LocalStorage(this.instance);

  Future<void> saveChatSession(domain.ChatSession session) async {
    final jsonString = jsonEncode(session.toJson());
    await instance.setString(_sessionsKey, jsonString);
  }

  Future<domain.ChatSession?> loadChatSession(String sessionId) async {
    final jsonString = instance.getString(_sessionsKey);
    if (jsonString == null) return null;
    
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return domain.ChatSession.fromJson(json);
  }

  Future<List<domain.ChatSession>> loadChatSessions() async {
    final jsonString = instance.getString(_sessionsKey);
    if (jsonString == null) return [];
    
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return [domain.ChatSession.fromJson(json)];
  }

  Future<void> clear() async {
    await instance.clear();
  }
}
