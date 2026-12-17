import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';
import 'package:servers_presentation/src/servers/views/connection_summary.dart';

void main() {
  test('summarizes a passed test as Connected with its latency', () {
    final test = ConnectionTest.success(
      latency: const Duration(milliseconds: 12),
    );

    expect(connectionSummary(test), 'Connected · 12 ms');
  });
}
