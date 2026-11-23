import 'dart:io';

/// Reads a recorded server capture from `test/fixtures/` in the package.
String fixture(String name) {
  // When running via very_good test --recursive, Directory.current is the
  // package root. Fixtures are in test/fixtures/.
  final testDir = Directory.current;
  return File('${testDir.path}/test/fixtures/$name').readAsStringSync();
}
