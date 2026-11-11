import 'dart:math' as math;

/// A user-facing error raised while evaluating a calculator expression.
class CalculatorException implements Exception {
  /// Creates an exception carrying a message suitable for the model.
  const CalculatorException(this.message);

  /// Describes what is wrong with the expression.
  final String message;
}

/// Evaluates a program of one or more statements with a recursive-descent
/// parser. No code is ever executed dynamically.
class CalculatorParser {
  /// Creates a parser over [_source].
  CalculatorParser(this._source);

  /// The maximum number of non-empty statements in one program.
  static const int maxStatements = 20;

  final String _source;

  /// Evaluates every statement and returns the last statement's value.
  double evaluate() {
    final statements = _source
        .split(RegExp(r'[;\n\r]'))
        .where((statement) => statement.trim().isNotEmpty)
        .toList();
    if (statements.isEmpty) {
      throw const CalculatorException('There is no expression to evaluate.');
    }
    if (statements.length > maxStatements) {
      throw const CalculatorException(
        'There are more than $maxStatements statements.',
      );
    }
    final variables = <String, double>{};
    var value = 0.0;
    for (var index = 0; index < statements.length; index++) {
      try {
        value = _StatementParser(statements[index], variables).parse();
      } on CalculatorException catch (error) {
        if (statements.length == 1) rethrow;
        throw CalculatorException('Statement ${index + 1}: ${error.message}');
      }
    }
    return value;
  }
}

typedef _FunctionBody = double Function(List<double> arguments);

class _FunctionSpec {
  const _FunctionSpec(this.minArguments, this.maxArguments, this.apply);

  final int minArguments;
  final int? maxArguments;
  final _FunctionBody apply;

  bool accepts(int count) {
    final max = maxArguments;
    return count >= minArguments && (max == null || count <= max);
  }

  String describeArity() {
    final max = maxArguments;
    if (max == null) {
      return 'at least $minArguments ${_plural(minArguments)}';
    }
    if (max == minArguments) return '$minArguments ${_plural(max)}';
    if (max == minArguments + 1) return '$minArguments or $max arguments';
    return '$minArguments to $max arguments';
  }

  static String _plural(int count) => count == 1 ? 'argument' : 'arguments';
}

const _maxFactorial = 170;
const _maxCombinatoric = 1000;
const _maxDepth = 50;

_FunctionSpec _unaryFn(double Function(double x) body) {
  double apply(List<double> arguments) => body(arguments[0]);
  return _FunctionSpec(1, 1, apply);
}

_FunctionSpec _binary(double Function(double a, double b) body) {
  double apply(List<double> arguments) => body(arguments[0], arguments[1]);
  return _FunctionSpec(2, 2, apply);
}

_FunctionSpec _variadic(int minimum, _FunctionBody body) =>
    _FunctionSpec(minimum, null, body);

double _requireWhole(double value, String name) {
  if (!value.isFinite || value != value.truncateToDouble()) {
    throw CalculatorException('"$name" needs whole numbers.');
  }
  return value;
}

double _factorial(double n) {
  final valid =
      n.isFinite && n >= 0 && n == n.truncateToDouble() && n <= _maxFactorial;
  if (!valid) {
    throw const CalculatorException(
      'Factorial needs a whole number from 0 to $_maxFactorial.',
    );
  }
  var result = 1.0;
  for (var i = 2; i <= n; i++) {
    result *= i;
  }
  return result;
}

double _gcd(double a, double b) {
  var x = a.abs();
  var y = b.abs();
  while (y != 0) {
    final remainder = x % y;
    x = y;
    y = remainder;
  }
  return x;
}

double _lcm(double a, double b) {
  if (a == 0 || b == 0) return 0;
  return (a / _gcd(a, b) * b).abs();
}

double _reduceWhole(
  String name,
  List<double> arguments,
  double Function(double a, double b) combine,
) {
  final values = [for (final value in arguments) _requireWhole(value, name)];
  return values.reduce(combine);
}

List<double> _combinatoricArguments(String name, List<double> arguments) {
  final n = _requireWhole(arguments[0], name);
  final k = _requireWhole(arguments[1], name);
  final valid = n >= 0 && k >= 0 && k <= n && n <= _maxCombinatoric;
  if (!valid) {
    throw CalculatorException(
      '"$name" needs whole numbers with 0 <= k <= n <= $_maxCombinatoric.',
    );
  }
  return [n, k];
}

double _comb(List<double> arguments) {
  final values = _combinatoricArguments('comb', arguments);
  final n = values[0];
  final k = math.min(values[1], n - values[1]);
  var result = 1.0;
  for (var i = 1; i <= k; i++) {
    result = result * (n - k + i) / i;
  }
  return result.roundToDouble();
}

double _perm(List<double> arguments) {
  final values = _combinatoricArguments('perm', arguments);
  final n = values[0];
  final k = values[1];
  var result = 1.0;
  for (var i = 0; i < k; i++) {
    result *= n - i;
  }
  return result;
}

double _mean(List<double> values) =>
    values.reduce((a, b) => a + b) / values.length;

double _median(List<double> arguments) {
  final sorted = [...arguments]..sort();
  final middle = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[middle];
  return (sorted[middle - 1] + sorted[middle]) / 2;
}

double _stdev(List<double> values) {
  final mean = _mean(values);
  var squares = 0.0;
  for (final value in values) {
    squares += (value - mean) * (value - mean);
  }
  return math.sqrt(squares / (values.length - 1));
}

double _round(List<double> arguments) {
  if (arguments.length == 1) return arguments[0].roundToDouble();
  final digits = arguments[1];
  final valid =
      digits == digits.truncateToDouble() && digits >= 0 && digits <= 15;
  if (!valid) {
    throw const CalculatorException(
      '"round" digits must be a whole number from 0 to 15.',
    );
  }
  final factor = math.pow(10, digits).toDouble();
  return (arguments[0] * factor).roundToDouble() / factor;
}

double _log(List<double> arguments) {
  if (arguments.length == 1) return math.log(arguments[0]) / math.ln10;
  return math.log(arguments[0]) / math.log(arguments[1]);
}

double _root(List<double> arguments) {
  final x = arguments[0];
  final n = arguments[1];
  if (n == 0) {
    throw const CalculatorException('"root" needs a non-zero degree.');
  }
  final isOddWhole = n == n.truncateToDouble() && n % 2 != 0;
  if (x < 0 && isOddWhole) return -math.pow(-x, 1 / n).toDouble();
  return math.pow(x, 1 / n).toDouble();
}

double _cbrt(double x) {
  final magnitude = math.pow(x.abs(), 1 / 3).toDouble();
  return x < 0 ? -magnitude : magnitude;
}

double _tanh(double x) {
  if (x.abs() > 20) return x.sign;
  final doubled = math.exp(2 * x);
  return (doubled - 1) / (doubled + 1);
}

double _hypot(double a, double b) => math.sqrt(a * a + b * b);

double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;

double _cosh(double x) => (math.exp(x) + math.exp(-x)) / 2;

final _meanSpec = _variadic(1, _mean);

final _functions = <String, _FunctionSpec>{
  'sqrt': _unaryFn(math.sqrt),
  'cbrt': _unaryFn(_cbrt),
  'abs': _unaryFn((x) => x.abs()),
  'floor': _unaryFn((x) => x.floorToDouble()),
  'ceil': _unaryFn((x) => x.ceilToDouble()),
  'trunc': _unaryFn((x) => x.truncateToDouble()),
  'sign': _unaryFn((x) => x.sign),
  'sin': _unaryFn(math.sin),
  'cos': _unaryFn(math.cos),
  'tan': _unaryFn(math.tan),
  'asin': _unaryFn(math.asin),
  'acos': _unaryFn(math.acos),
  'atan': _unaryFn(math.atan),
  'sinh': _unaryFn(_sinh),
  'cosh': _unaryFn(_cosh),
  'tanh': _unaryFn(_tanh),
  'exp': _unaryFn(math.exp),
  'ln': _unaryFn(math.log),
  'log2': _unaryFn((x) => math.log(x) / math.ln2),
  'deg': _unaryFn((x) => x * 180 / math.pi),
  'rad': _unaryFn((x) => x * math.pi / 180),
  'fact': _unaryFn(_factorial),
  'round': const _FunctionSpec(1, 2, _round),
  'log': const _FunctionSpec(1, 2, _log),
  'root': _binary((x, n) => _root([x, n])),
  'pow': _binary((a, b) => math.pow(a, b).toDouble()),
  'atan2': _binary(math.atan2),
  'hypot': _binary(_hypot),
  'comb': const _FunctionSpec(2, 2, _comb),
  'perm': const _FunctionSpec(2, 2, _perm),
  'min': _variadic(1, (values) => values.reduce(math.min)),
  'max': _variadic(1, (values) => values.reduce(math.max)),
  'sum': _variadic(1, (values) => values.reduce((a, b) => a + b)),
  'avg': _meanSpec,
  'mean': _meanSpec,
  'median': _variadic(1, _median),
  'stdev': _variadic(2, _stdev),
  'gcd': _variadic(2, (values) => _reduceWhole('gcd', values, _gcd)),
  'lcm': _variadic(2, (values) => _reduceWhole('lcm', values, _lcm)),
};

const _constants = <String, double>{
  'pi': math.pi,
  'e': math.e,
  'tau': 2 * math.pi,
};

class _StatementParser {
  _StatementParser(this._source, this._variables);

  final String _source;
  final Map<String, double> _variables;
  int _pos = 0;
  int _depth = 0;

  static final _assignment = RegExp(r'\s*([a-zA-Z][a-zA-Z0-9_]*)\s*=(?!=)');
  static final _identifierPattern = RegExp('[a-zA-Z][a-zA-Z0-9_]*');
  static final _numberPattern = RegExp(r'\d*\.?\d*');
  static final _exponentPattern = RegExp(r'[eE][+-]?\d+');

  double parse() {
    final target = _assignmentTarget();
    final value = _expression();
    _skipSpaces();
    if (_pos < _source.length) {
      final char = _source[_pos];
      if (char == ')') {
        throw const CalculatorException('Unbalanced parentheses.');
      }
      throw CalculatorException('Unexpected "$char" at position ${_pos + 1}.');
    }
    if (!value.isFinite) {
      throw const CalculatorException('The result is not a finite number.');
    }
    if (target != null) _variables[target] = value;
    return value;
  }

  String? _assignmentTarget() {
    final match = _assignment.matchAsPrefix(_source);
    if (match == null) return null;
    final name = match.group(1)!.toLowerCase();
    if (_functions.containsKey(name) || _constants.containsKey(name)) {
      throw CalculatorException(
        '"$name" is a function or constant name and cannot be assigned.',
      );
    }
    _pos = match.end;
    return name;
  }

  double _expression() {
    var value = _term();
    while (true) {
      if (_match('+')) {
        value += _term();
      } else if (_match('-')) {
        value -= _term();
      } else {
        return value;
      }
    }
  }

  double _term() {
    var value = _unary();
    while (true) {
      if (_match('*')) {
        value *= _unary();
      } else if (_match('/')) {
        value /= _nonZeroDivisor();
      } else if (_match('%')) {
        value %= _nonZeroDivisor();
      } else if (_startsImplicitFactor()) {
        value *= _unary();
      } else {
        return value;
      }
    }
  }

  double _nonZeroDivisor() {
    final divisor = _unary();
    if (divisor == 0) throw const CalculatorException('Division by zero.');
    return divisor;
  }

  bool _startsImplicitFactor() {
    _skipSpaces();
    if (_pos >= _source.length) return false;
    final char = _source[_pos];
    return char == '(' || _isLetter(char);
  }

  double _unary() {
    if (_match('-')) return -_unary();
    if (_match('+')) return _unary();
    return _power();
  }

  double _power() {
    final base = _postfix();
    if (_matchPowerOperator()) return math.pow(base, _unary()).toDouble();
    return base;
  }

  double _postfix() {
    var value = _primary();
    while (_match('!')) {
      value = _factorial(value);
    }
    return value;
  }

  double _primary() {
    _skipSpaces();
    if (_pos >= _source.length) {
      throw const CalculatorException('The expression ended unexpectedly.');
    }
    if (_match('(')) {
      _enter();
      final value = _expression();
      _expectClose();
      _depth--;
      return value;
    }
    final char = _source[_pos];
    if (_isDigit(char) || char == '.') return _number();
    if (_isLetter(char)) return _identifier();
    throw CalculatorException('Unexpected "$char" at position ${_pos + 1}.');
  }

  double _number() {
    final match = _numberPattern.matchAsPrefix(_source, _pos)!;
    final text = match.group(0)!;
    if (!text.contains(RegExp(r'\d'))) {
      throw CalculatorException('Invalid number "$text".');
    }
    final mantissa = text.endsWith('.') ? '${text}0' : text;
    final exponent = _exponentPattern.matchAsPrefix(_source, match.end);
    final value = double.tryParse('$mantissa${exponent?.group(0) ?? ''}');
    if (value == null) {
      throw CalculatorException('Invalid number "$text".');
    }
    _pos = exponent?.end ?? match.end;
    return value;
  }

  double _identifier() {
    final match = _identifierPattern.matchAsPrefix(_source, _pos)!;
    final name = match.group(0)!.toLowerCase();
    _pos = match.end;
    final function = _functions[name];
    if (function != null) return _call(name, function);
    final constant = _constants[name];
    if (constant != null) return constant;
    final variable = _variables[name];
    if (variable != null) return variable;
    throw CalculatorException('Unknown name "$name".');
  }

  double _call(String name, _FunctionSpec function) {
    if (!_match('(')) {
      throw CalculatorException('Function "$name" needs parentheses.');
    }
    _enter();
    final arguments = _arguments();
    _depth--;
    if (!function.accepts(arguments.length)) {
      throw CalculatorException('"$name" expects ${function.describeArity()}.');
    }
    if (arguments.any((argument) => !argument.isFinite)) {
      throw const CalculatorException('The result is not a finite number.');
    }
    final result = function.apply(arguments);
    if (!result.isFinite) {
      throw CalculatorException('"$name" is undefined for that input.');
    }
    return result;
  }

  List<double> _arguments() {
    final arguments = <double>[];
    if (_match(')')) return arguments;
    do {
      arguments.add(_expression());
    } while (_match(','));
    _expectClose();
    return arguments;
  }

  void _enter() {
    _depth++;
    if (_depth > _maxDepth) {
      throw const CalculatorException(
        'The expression is nested more than $_maxDepth levels deep.',
      );
    }
  }

  void _expectClose() {
    if (!_match(')')) {
      throw const CalculatorException('Unbalanced parentheses.');
    }
  }

  bool _matchPowerOperator() {
    _skipSpaces();
    if (_pos >= _source.length) return false;
    if (_source[_pos] == '^') {
      _pos++;
      return true;
    }
    if (_source.startsWith('**', _pos)) {
      _pos += 2;
      return true;
    }
    return false;
  }

  bool _match(String char) {
    _skipSpaces();
    if (_pos < _source.length && _source[_pos] == char) {
      _pos++;
      return true;
    }
    return false;
  }

  void _skipSpaces() {
    while (_pos < _source.length && _source[_pos].trim().isEmpty) {
      _pos++;
    }
  }

  static bool _isDigit(String char) =>
      char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57;

  static bool _isLetter(String char) {
    final code = char.codeUnitAt(0);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  }
}
