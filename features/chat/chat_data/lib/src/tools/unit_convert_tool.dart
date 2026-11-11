import 'package:chat_domain/chat_domain.dart';

/// Converts a value between units of the same kind.
class UnitConvertTool implements ChatTool {
  const UnitConvertTool();

  @override
  String get name => 'unit_convert';

  @override
  String get description =>
      'Converts a number between units of length, mass, volume, '
      'temperature, speed, time, or data size.';

  @override
  Map<String, Object?> get parameters => const {
    'type': 'object',
    'properties': {
      'value': {'type': 'number', 'description': 'The amount to convert.'},
      'from': {'type': 'string', 'description': 'Unit to convert from.'},
      'to': {'type': 'string', 'description': 'Unit to convert to.'},
    },
    'required': ['value', 'from', 'to'],
  };

  @override
  Future<({bool success, String content})> execute(
    Map<String, Object?> arguments,
  ) async {
    final rawValue = arguments['value'];
    final value = switch (rawValue) {
      final num number => number.toDouble(),
      final String text => double.tryParse(text.trim()),
      _ => null,
    };
    if (value == null || !value.isFinite) {
      return (success: false, content: 'A numeric "value" is required.');
    }
    final from = arguments['from'];
    final to = arguments['to'];
    if (from is! String || from.trim().isEmpty) {
      return (success: false, content: 'A non-empty "from" unit is required.');
    }
    if (to is! String || to.trim().isEmpty) {
      return (success: false, content: 'A non-empty "to" unit is required.');
    }

    final fromUnit = _lookup(from);
    final toUnit = _lookup(to);
    if (fromUnit == null) return _unknownUnit(from);
    if (toUnit == null) return _unknownUnit(to);
    if (fromUnit.category != toUnit.category) {
      return (
        success: false,
        content:
            'Cannot convert ${fromUnit.category.label} to '
            '${toUnit.category.label}. Supported ${fromUnit.category.label} '
            'units: ${fromUnit.category.supported}.',
      );
    }

    final base = fromUnit.toBase(value);
    final result = toUnit.fromBase(base);
    final text = _formatNumber(result);
    return (
      success: true,
      content: '${_formatNumber(value)} ${fromUnit.symbol} = $text '
          '${toUnit.symbol}',
    );
  }

  static ({bool success, String content}) _unknownUnit(String unit) {
    final all = _categories.map((c) => '${c.label}: ${c.supported}').join('\n');
    return (
      success: false,
      content: 'Unknown unit "$unit". Supported units:\n$all',
    );
  }

  static _Unit? _lookup(String raw) {
    final key = raw.trim().toLowerCase();
    return _unitsByAlias[key];
  }

  static String _formatNumber(double value) {
    final rounded = double.parse(value.toStringAsPrecision(10));
    if (rounded == 0) return '0';
    final isWhole = rounded == rounded.truncateToDouble();
    if (isWhole && rounded.abs() < 1e15) return rounded.toInt().toString();
    return rounded.toString();
  }

  static final List<_Category> _categories = [
    _linear('length', 'm', {
      'm': ['m', 'meter', 'meters', 'metre', 'metres'],
      'mm': ['mm', 'millimeter', 'millimeters', 'millimetre', 'millimetres'],
      'cm': ['cm', 'centimeter', 'centimeters', 'centimetre', 'centimetres'],
      'km': ['km', 'kilometer', 'kilometers', 'kilometre', 'kilometres'],
      'in': ['in', 'inch', 'inches'],
      'ft': ['ft', 'foot', 'feet'],
      'yd': ['yd', 'yard', 'yards'],
      'mi': ['mi', 'mile', 'miles'],
    }, {
      'm': 1,
      'mm': 0.001,
      'cm': 0.01,
      'km': 1000,
      'in': 0.0254,
      'ft': 0.3048,
      'yd': 0.9144,
      'mi': 1609.344,
    }),
    _linear('mass', 'kg', {
      'kg': ['kg', 'kilogram', 'kilograms', 'kilo', 'kilos'],
      'g': ['g', 'gram', 'grams'],
      'mg': ['mg', 'milligram', 'milligrams'],
      'lb': ['lb', 'lbs', 'pound', 'pounds'],
      'oz': ['oz', 'ounce', 'ounces'],
      't': ['t', 'tonne', 'tonnes', 'metric ton', 'metric tons'],
    }, {
      'kg': 1,
      'g': 0.001,
      'mg': 0.000001,
      'lb': 0.45359237,
      'oz': 0.028349523125,
      't': 1000,
    }),
    _linear('volume', 'l', {
      'l': ['l', 'liter', 'liters', 'litre', 'litres'],
      'ml': ['ml', 'milliliter', 'milliliters', 'millilitre', 'millilitres'],
      'gal': ['gal', 'gallon', 'gallons', 'us gallon', 'us gallons'],
      'qt': ['qt', 'quart', 'quarts'],
      'pt': ['pt', 'pint', 'pints'],
      'cup': ['cup', 'cups'],
      'fl oz': ['fl oz', 'floz', 'fluid ounce', 'fluid ounces'],
      'tbsp': ['tbsp', 'tablespoon', 'tablespoons'],
      'tsp': ['tsp', 'teaspoon', 'teaspoons'],
    }, {
      'l': 1,
      'ml': 0.001,
      'gal': 3.785411784,
      'qt': 0.946352946,
      'pt': 0.473176473,
      'cup': 0.2365882365,
      'fl oz': 0.0295735295625,
      'tbsp': 0.01478676478125,
      'tsp': 0.00492892159375,
    }),
    _linear('speed', 'm/s', {
      'm/s': ['m/s', 'mps', 'meters per second', 'metres per second'],
      'km/h': ['km/h', 'kph', 'kmh', 'kilometers per hour', 'kilometres per hour'],
      'mph': ['mph', 'mi/h', 'miles per hour'],
      'kn': ['kn', 'kt', 'knot', 'knots'],
      'ft/s': ['ft/s', 'fps', 'feet per second'],
    }, {
      'm/s': 1,
      'km/h': 1 / 3.6,
      'mph': 0.44704,
      'kn': 1852 / 3600,
      'ft/s': 0.3048,
    }),
    _linear('time', 's', {
      's': ['s', 'sec', 'secs', 'second', 'seconds'],
      'ms': ['ms', 'millisecond', 'milliseconds'],
      'min': ['min', 'mins', 'minute', 'minutes'],
      'h': ['h', 'hr', 'hrs', 'hour', 'hours'],
      'day': ['d', 'day', 'days'],
      'week': ['wk', 'week', 'weeks'],
      'year': ['yr', 'year', 'years'],
    }, {
      's': 1,
      'ms': 0.001,
      'min': 60,
      'h': 3600,
      'day': 86400,
      'week': 604800,
      'year': 31557600,
    }),
    _linear('data size', 'B', {
      'B': ['b', 'byte', 'bytes'],
      'KB': ['kb', 'kilobyte', 'kilobytes'],
      'MB': ['mb', 'megabyte', 'megabytes'],
      'GB': ['gb', 'gigabyte', 'gigabytes'],
      'TB': ['tb', 'terabyte', 'terabytes'],
      'KiB': ['kib', 'kibibyte', 'kibibytes'],
      'MiB': ['mib', 'mebibyte', 'mebibytes'],
      'GiB': ['gib', 'gibibyte', 'gibibytes'],
      'bit': ['bit', 'bits'],
    }, {
      'B': 1,
      'KB': 1e3,
      'MB': 1e6,
      'GB': 1e9,
      'TB': 1e12,
      'KiB': 1024,
      'MiB': 1048576,
      'GiB': 1073741824,
      'bit': 0.125,
    }),
    _temperature(),
  ];

  static final Map<String, _Unit> _unitsByAlias = {
    for (final category in _categories)
      for (final unit in category.units)
        for (final alias in unit.aliases) alias: unit,
  };

  static _Category _linear(
    String label,
    String baseSymbol,
    Map<String, List<String>> aliases,
    Map<String, double> factors,
  ) {
    final category = _Category(label);
    for (final entry in aliases.entries) {
      final factor = factors[entry.key]!;
      category.units.add(
        _Unit(
          category: category,
          symbol: entry.key,
          aliases: entry.value,
          toBase: (value) => value * factor,
          fromBase: (value) => value / factor,
        ),
      );
    }
    return category;
  }

  static _Category _temperature() {
    final category = _Category('temperature');
    category.units.addAll([
      _Unit(
        category: category,
        symbol: 'C',
        aliases: const [
          'c',
          'celsius',
          'degc',
          'deg c',
          '°c',
          'degrees celsius',
          'degrees c',
        ],
        toBase: (value) => value,
        fromBase: (value) => value,
      ),
      _Unit(
        category: category,
        symbol: 'F',
        aliases: const [
          'f',
          'fahrenheit',
          'degf',
          'deg f',
          '°f',
          'degrees fahrenheit',
          'degrees f',
        ],
        toBase: (value) => (value - 32) * 5 / 9,
        fromBase: (value) => value * 9 / 5 + 32,
      ),
      _Unit(
        category: category,
        symbol: 'K',
        aliases: const ['k', 'kelvin', 'kelvins'],
        toBase: (value) => value - 273.15,
        fromBase: (value) => value + 273.15,
      ),
    ]);
    return category;
  }
}

class _Category {
  _Category(this.label);

  final String label;
  final List<_Unit> units = [];

  String get supported => units.map((unit) => unit.symbol).join(', ');
}

class _Unit {
  const _Unit({
    required this.category,
    required this.symbol,
    required this.aliases,
    required this.toBase,
    required this.fromBase,
  });

  final _Category category;
  final String symbol;
  final List<String> aliases;
  final double Function(double) toBase;
  final double Function(double) fromBase;
}
