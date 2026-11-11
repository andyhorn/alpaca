import 'package:chat_data/src/tools/calculator_tool.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tool = CalculatorTool();

  Future<({bool success, String content})> calc(Object? expression) =>
      tool.execute({'expression': expression});

  group('CalculatorTool', () {
    test('exposes the function spec', () {
      expect(tool.name, equals('calculator'));
      expect(tool.parameters['required'], equals(['expression']));
    });

    test('respects precedence and parentheses', () async {
      expect((await calc('2 + 3 * 4')).content, equals('14'));
      expect((await calc('(2 + 3) * 4')).content, equals('20'));
      expect((await calc('10 - 4 - 3')).content, equals('3'));
      expect((await calc('7 % 4')).content, equals('3'));
    });

    test('power is right associative and binds tighter than unary minus',
        () async {
      expect((await calc('2 ^ 3 ^ 2')).content, equals('512'));
      expect((await calc('-2 ^ 2')).content, equals('-4'));
      expect((await calc('2 ^ -1')).content, equals('0.5'));
    });

    test('supports unary minus and decimals', () async {
      expect((await calc('-(3 + 2)')).content, equals('-5'));
      expect((await calc('1.5 * 2')).content, equals('3'));
      expect((await calc('0.1 + 0.2')).content, equals('0.3'));
      expect((await calc('--4')).content, equals('4'));
    });

    test('supports functions and constants', () async {
      expect((await calc('sqrt(16)')).content, equals('4'));
      expect((await calc('abs(-3)')).content, equals('3'));
      expect((await calc('round(2.5)')).content, equals('3'));
      expect((await calc('floor(2.9)')).content, equals('2'));
      expect((await calc('ceil(2.1)')).content, equals('3'));
      expect((await calc('log(1000)')).content, equals('3'));
      expect((await calc('ln(e)')).content, equals('1'));
      expect((await calc('cos(0)')).content, equals('1'));
      expect((await calc('sin(0)')).content, equals('0'));
      expect((await calc('tan(0)')).content, equals('0'));
      expect((await calc('PI')).content, equals('3.14159265359'));
    });

    test('rejects division by zero', () async {
      final result = await calc('1 / 0');

      expect(result.success, isFalse);
      expect(result.content, contains('Division by zero'));
      expect((await calc('5 % 0')).success, isFalse);
    });

    test('rejects unbalanced parentheses', () async {
      final open = await calc('(1 + 2');
      final close = await calc('1 + 2)');

      expect(open.success, isFalse);
      expect(open.content, contains('Unbalanced'));
      expect(close.success, isFalse);
      expect(close.content, contains('Unbalanced'));
    });

    test('rejects unknown identifiers and bad syntax', () async {
      final unknown = await calc('foo + 1');

      expect(unknown.success, isFalse);
      expect(unknown.content, contains('foo'));
      expect((await calc('2 +')).success, isFalse);
      expect((await calc('2 \$ 3')).success, isFalse);
      expect((await calc('sqrt 4')).success, isFalse);
      expect((await calc('1.2.3')).success, isFalse);
      expect((await calc('.')).success, isFalse);
    });

    test('rejects non-finite results', () async {
      expect((await calc('ln(0)')).success, isFalse);
      expect((await calc('sqrt(-1)')).success, isFalse);
      expect((await calc('10 ^ 1000')).success, isFalse);
    });

    test('rejects missing or overlong expressions', () async {
      expect((await calc(null)).success, isFalse);
      expect((await calc('  ')).success, isFalse);
      final long = '1+' * 1001;
      final result = await calc(long);
      expect(result.success, isFalse);
      expect(result.content, contains('2000'));
    });

    test('accepts an expression at the length limit', () async {
      final atLimit = '${'1+' * 999}1';

      expect(atLimit.length, equals(1999));
      expect((await calc(atLimit)).content, equals('1000'));
    });

    test('description mentions a multi-statement example', () {
      expect(tool.description, contains('r = 3; pi * r^2'));
    });

    group('functions with several arguments', () {
      Future<void> expectValue(String expression, String expected) async {
        final result = await calc(expression);
        expect(result.success, isTrue, reason: '$expression: ${result.content}');
        expect(result.content, equals(expected), reason: expression);
      }

      test('min, max and nested calls', () async {
        await expectValue('min(3, 1, 2)', '1');
        await expectValue('max(1, 5, 3)', '5');
        await expectValue('max(7)', '7');
        await expectValue('max(sqrt(16), min(3, abs(-2)^2))', '4');
      });

      test('pow, root, hypot and atan2', () async {
        await expectValue('pow(2, 10)', '1024');
        await expectValue('root(27, 3)', '3');
        await expectValue('root(-8, 3)', '-2');
        await expectValue('root(16, 2)', '4');
        await expectValue('hypot(3, 4)', '5');
        await expectValue('atan2(1, 1)', '0.785398163397');
      });

      test('gcd, lcm, comb and perm', () async {
        await expectValue('gcd(12, 18)', '6');
        await expectValue('gcd(12, 18, 8)', '2');
        await expectValue('gcd(-12, 18)', '6');
        await expectValue('lcm(4, 6)', '12');
        await expectValue('lcm(2, 3, 4)', '12');
        await expectValue('lcm(0, 5)', '0');
        await expectValue('comb(5, 2)', '10');
        await expectValue('comb(5, 0)', '1');
        await expectValue('comb(52, 5)', '2598960');
        await expectValue('perm(5, 2)', '20');
        await expectValue('perm(5, 5)', '120');
      });

      test('statistics', () async {
        await expectValue('sum(1, 2, 3)', '6');
        await expectValue('avg(1, 2, 3, 4)', '2.5');
        await expectValue('mean(2, 4)', '3');
        await expectValue('median(3, 1, 2)', '2');
        await expectValue('median(4, 1, 3, 2)', '2.5');
        await expectValue('stdev(1, 3, 5)', '2');
        await expectValue('stdev(2, 4)', '1.41421356237');
      });

      test('log with a base and round with digits', () async {
        await expectValue('log(100)', '2');
        await expectValue('log(8, 2)', '3');
        await expectValue('log2(8)', '3');
        await expectValue('round(2.5)', '3');
        await expectValue('round(3.14159, 2)', '3.14');
        await expectValue('round(1234.5678, 1)', '1234.6');
        await expectValue('round(2.5, 0)', '3');
      });
    });

    group('more one-argument functions', () {
      Future<void> expectValue(String expression, String expected) async {
        final result = await calc(expression);
        expect(result.success, isTrue, reason: '$expression: ${result.content}');
        expect(result.content, equals(expected), reason: expression);
      }

      test('inverse trig, hyperbolic and exponential', () async {
        await expectValue('asin(1)', '1.57079632679');
        await expectValue('acos(1)', '0');
        await expectValue('atan(1)', '0.785398163397');
        await expectValue('sinh(0)', '0');
        await expectValue('sinh(1)', '1.17520119364');
        await expectValue('cosh(0)', '1');
        await expectValue('tanh(0)', '0');
        await expectValue('exp(0)', '1');
        await expectValue('exp(1)', '2.71828182846');
      });

      test('cbrt, sign, trunc, deg, rad and fact', () async {
        await expectValue('cbrt(27)', '3');
        await expectValue('cbrt(-8)', '-2');
        await expectValue('sign(-5)', '-1');
        await expectValue('sign(0)', '0');
        await expectValue('sign(4)', '1');
        await expectValue('trunc(-2.7)', '-2');
        await expectValue('deg(pi)', '180');
        await expectValue('rad(180)', '3.14159265359');
        await expectValue('fact(5)', '120');
        await expectValue('fact(0)', '1');
      });
    });

    group('factorial', () {
      Future<String> value(String expression) async =>
          (await calc(expression)).content;

      test('postfix factorial', () async {
        expect(await value('5!'), equals('120'));
        expect(await value('0!'), equals('1'));
        expect(await value('(2 + 1)!'), equals('6'));
        expect(await value('3!!'), equals('720'));
        expect(await value('5! / 4!'), equals('5'));
        expect(await value('2 * 3!'), equals('12'));
      });

      test('binds tighter than unary minus and power', () async {
        expect(await value('-3!'), equals('-6'));
        expect(await value('2^3!'), equals('64'));
      });

      test('allows 170 but rejects larger, fractional and negative', () async {
        expect((await calc('170!')).success, isTrue);
        final tooBig = await calc('171!');
        expect(tooBig.success, isFalse);
        expect(tooBig.content, contains('170'));
        expect((await calc('3.5!')).success, isFalse);
        expect((await calc('(0 - 1)!')).success, isFalse);
        expect((await calc('fact(171)')).success, isFalse);
      });
    });

    group('constants and syntax', () {
      Future<String> value(String expression) async =>
          (await calc(expression)).content;

      test('tau and pi', () async {
        expect(await value('tau'), equals('6.28318530718'));
        expect(await value('2pi'), equals('6.28318530718'));
      });

      test('** is an alias for ^', () async {
        expect(await value('2 ** 3'), equals('8'));
        expect(await value('2 ** 3 ** 2'), equals('512'));
        expect(await value('-2 ** 2'), equals('-4'));
      });

      test('scientific notation', () async {
        expect(await value('1.5e-3'), equals('0.0015'));
        expect(await value('2E5'), equals('200000'));
        expect(await value('2e+3'), equals('2000'));
        expect(await value('1e3 + 1'), equals('1001'));
        expect(await value('.5e1'), equals('5'));
        expect(await value('5.e1'), equals('50'));
      });

      test('an e that is not an exponent is the constant', () async {
        expect(await value('2e'), equals('5.43656365692'));
        expect(await value('2 e'), equals('5.43656365692'));
        expect(await value('x = 1; 2e+x'), equals('6.43656365692'));
        expect(await value('2exp(0)'), equals('2'));
        expect(await value('e^1'), equals('2.71828182846'));
      });

      test('implicit multiplication', () async {
        expect(await value('3(4+5)'), equals('27'));
        expect(await value('(2)(3)'), equals('6'));
        expect(await value('(1+1)(2+2)'), equals('8'));
        expect(await value('2 sqrt(16)'), equals('8'));
        expect(await value('x = 5; 2x'), equals('10'));
        expect(await value('x = 3; x(2)'), equals('6'));
        expect(await value('x = 2; 3x^2'), equals('12'));
        expect(await value('x = 2; y = 3; xy'), contains('Unknown name'));
        expect(await value('x = 2; y = 3; x y'), equals('6'));
        expect(await value('pi(2)'), equals('6.28318530718'));
      });

      test('a function name is not implicitly multiplied by parentheses',
          () async {
        final result = await calc('sqrt 4');

        expect(result.success, isFalse);
        expect(result.content, contains('needs parentheses'));
        expect((await calc('2 3')).success, isFalse);
      });
    });

    group('variables and statements', () {
      Future<String> value(String expression) async =>
          (await calc(expression)).content;

      test('semicolons and newlines separate statements', () async {
        expect(await value('r = 3; pi * r^2'), equals('28.2743338823'));
        expect(await value('x = 2\ny = x * 3\ny + 1'), equals('7'));
        expect(await value('1; 2; 3'), equals('3'));
        expect(await value('1;2;'), equals('2'));
        expect(await value('1\r\n2'), equals('2'));
      });

      test('an assignment as the last statement is the result', () async {
        expect(await value('x = 5'), equals('5'));
      });

      test('names are case-insensitive and can be reassigned', () async {
        expect(await value('X = 4; x + 1'), equals('5'));
        expect(await value('x = 1; x = x + 1; x'), equals('2'));
        expect(await value('my_var2 = 3; MY_VAR2 * 2'), equals('6'));
      });

      test('rejects assigning to functions and constants', () async {
        final constant = await calc('pi = 3');
        final function = await calc('sqrt = 3');

        expect(constant.success, isFalse);
        expect(constant.content, contains('pi'));
        expect(function.success, isFalse);
        expect(function.content, contains('sqrt'));
        expect((await calc('e = 2')).success, isFalse);
      });

      test('rejects unknown variables and names the failing statement',
          () async {
        final result = await calc('x = 1; y + 1');

        expect(result.success, isFalse);
        expect(result.content, contains('Unknown name "y"'));
        expect(result.content, contains('Statement 2'));
      });

      test('does not leak variables between calls', () async {
        await calc('x = 5');

        expect((await calc('x')).success, isFalse);
      });

      test('reports errors from earlier statements', () async {
        expect((await calc('x = 1 / 0; 2')).content, contains('Division'));
        expect((await calc('1 +; 2')).success, isFalse);
        expect((await calc('x = ; 2')).success, isFalse);
        expect((await calc('x = 10 ^ 1000; 1')).success, isFalse);
      });

      test('rejects an expression with no statements', () async {
        final result = await calc(' ; \n ; ');

        expect(result.success, isFalse);
      });

      test('allows 20 statements but not 21', () async {
        final twenty = List.generate(20, (i) => 'x$i = $i').join(';');
        final twentyOne = List.generate(21, (i) => 'x$i = $i').join(';');

        expect((await calc(twenty)).content, equals('19'));
        final result = await calc(twentyOne);
        expect(result.success, isFalse);
        expect(result.content, contains('20'));
      });
    });

    group('nesting depth', () {
      test('allows 50 levels of parentheses and rejects 51', () async {
        final fifty = '${'(' * 50}1${')' * 50}';
        final fiftyOne = '${'(' * 51}1${')' * 51}';

        expect((await calc(fifty)).content, equals('1'));
        final result = await calc(fiftyOne);
        expect(result.success, isFalse);
        expect(result.content, contains('nested'));
      });

      test('counts function calls', () async {
        final fifty = '${'abs(' * 50}1${')' * 50}';
        final fiftyOne = '${'abs(' * 51}1${')' * 51}';

        expect((await calc(fifty)).content, equals('1'));
        expect((await calc(fiftyOne)).content, contains('nested'));
      });

      test('fails cleanly instead of overflowing the stack', () async {
        final result = await calc('(' * 1500);

        expect(result.success, isFalse);
        expect(result.content, contains('nested'));
      });
    });

    group('argument errors', () {
      Future<String> error(String expression) async {
        final result = await calc(expression);
        expect(result.success, isFalse, reason: expression);
        return result.content;
      }

      test('name the function and the expected count', () async {
        expect(await error('sqrt(1, 2)'), allOf(contains('"sqrt"'), contains('1 argument')));
        expect(await error('sqrt()'), contains('1 argument'));
        expect(await error('pow(2)'), allOf(contains('"pow"'), contains('2 arguments')));
        expect(await error('log(1, 2, 3)'), contains('1 or 2 arguments'));
        expect(await error('round(1, 2, 3)'), contains('1 or 2 arguments'));
        expect(await error('max()'), allOf(contains('"max"'), contains('at least 1 argument')));
        expect(await error('stdev(5)'), contains('at least 2 arguments'));
        expect(await error('gcd(4)'), contains('at least 2 arguments'));
        expect(await error('comb(5)'), contains('2 arguments'));
        expect(await error('hypot(1, 2, 3)'), contains('2 arguments'));
      });

      test('reject bad argument values', () async {
        expect(await error('gcd(1.5, 3)'), contains('whole'));
        expect(await error('lcm(2, 0.5)'), contains('whole'));
        expect(await error('comb(2, 5)'), contains('comb'));
        expect(await error('perm(5, -1)'), contains('perm'));
        expect(await error('comb(2000, 1)'), contains('1000'));
        expect(await error('round(1.5, 20)'), contains('digits'));
        expect(await error('round(1.5, 0.5)'), contains('digits'));
        expect(await error('root(4, 0)'), contains('root'));
        expect(await error('root(-4, 2)'), contains('undefined'));
        expect(await error('log(2, 1)'), contains('undefined'));
        expect(await error('log(-1, 2)'), contains('undefined'));
        expect(await error('asin(2)'), contains('undefined'));
        expect(await error('gcd(10^1000, 2)'), contains('finite'));
      });

      test('report missing closing parentheses and stray commas', () async {
        expect(await error('max(1, 2'), contains('Unbalanced'));
        expect(await error('max(1,)'), isNotEmpty);
        expect(await error('1, 2'), contains('","'));
        expect(await error('foo(1)'), contains('Unknown name "foo"'));
      });
    });
  });
}
