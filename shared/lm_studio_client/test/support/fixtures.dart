import 'dart:io';

/// Reads a recorded server capture from `fixtures/` in the same directory as this file.
String fixture(String name) {
  final testDir = Directory.current;
  return File('${testDir.path}/fixtures/$name').readAsStringSync();
}
