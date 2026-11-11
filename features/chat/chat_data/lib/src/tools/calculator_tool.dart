import 'package:chat_data/src/tools/calculator_parser.dart';
import 'package:chat_domain/chat_domain.dart';

/// Evaluates an arithmetic expression with a hand-written parser.
class CalculatorTool implements ChatTool {
  const CalculatorTool();

  static const int maxExpressionLength = 2000;

  @override
  String get name => 'calculator';

  @override
  String get description =>
      'Evaluates a math expression. Operators: + - * / % ^ (or **) and n!. '
      'Functions: sqrt cbrt abs round(x,digits) floor ceil trunc sign sin cos '
      'tan asin acos atan atan2 sinh cosh tanh exp ln log(x,base) log2 pow '
      'root(x,n) deg rad fact hypot min max sum avg median stdev gcd lcm '
      'comb perm. Constants: pi e tau. Numbers may use 1.5e-3 and implicit '
      'multiplication (2pi). Separate statements with ; or a newline and use '
      'name = value to store variables, for example "r = 3; pi * r^2".';

  @override
  Map<String, Object?> get parameters => const {
    'type': 'object',
    'properties': {
      'expression': {
        'type': 'string',
        'description': 'The expression, for example "2 * (3 + 4)".',
      },
    },
    'required': ['expression'],
  };

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) async {
    final expression = arguments['expression'];
    if (expression is! String || expression.trim().isEmpty) {
      return (success: false, content: 'A non-empty "expression" is required.');
    }
    if (expression.length > maxExpressionLength) {
      return (
        success: false,
        content: 'The expression is longer than $maxExpressionLength '
            'characters.',
      );
    }
    try {
      final value = CalculatorParser(expression).evaluate();
      if (!value.isFinite) {
        return (success: false, content: 'The result is not a finite number.');
      }
      return (success: true, content: _format(value));
    } on CalculatorException catch (error) {
      return (success: false, content: error.message);
    }
  }

  static String _format(double value) {
    final rounded = double.parse(value.toStringAsPrecision(12));
    if (rounded == 0) return '0';
    final isWhole = rounded == rounded.truncateToDouble();
    if (isWhole && rounded.abs() < 1e15) return rounded.toInt().toString();
    return rounded.toString();
  }
}
