import 'dart:io';

/// Reads a recorded server capture from `test/fixtures/`.
String fixture(String name) => File('test/fixtures/$name').readAsStringSync();
