import 'package:servers_data/servers_data.dart';

/// An in-memory [TokenStore] whose operations can be made to fail.
class MemoryTokenStore implements TokenStore {
  final Map<String, String> tokens = {};

  Object? readError;
  Object? writeError;
  Object? deleteError;

  @override
  Future<String?> read(String id) async {
    if (readError case final error?) throw error;
    return tokens[id];
  }

  @override
  Future<void> write(String id, String token) async {
    if (writeError case final error?) throw error;
    tokens[id] = token;
  }

  @override
  Future<void> delete(String id) async {
    if (deleteError case final error?) throw error;
    tokens.remove(id);
  }
}
