import 'dart:io';

/// Reads a recorded server capture from `shared/lm_studio_client/test/fixtures/`.
String fixture(String name) => File('shared/lm_studio_client/test/fixtures/$name').readAsStringSync();
