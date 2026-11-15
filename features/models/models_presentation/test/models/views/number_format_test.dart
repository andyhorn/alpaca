import 'package:flutter_test/flutter_test.dart';
import 'package:models_presentation/src/models/views/number_format.dart';

void main() {
  for (final (value, text) in [
    (0, '0'),
    (999, '999'),
    (1000, '1.0K'),
    (12345, '12.3K'),
    (999949, '999.9K'),
    (999950, '1.0M'),
    (999960, '1.0M'),
    (1250000, '1.3M'),
    (7035824, '7.0M'),
  ]) {
    test('formatCompactCount($value) is $text', () {
      expect(formatCompactCount(value), text);
    });
  }
}
