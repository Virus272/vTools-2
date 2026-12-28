import 'dart:math' as math;

import 'package:math_expressions/math_expressions.dart';

class CalculationEngine {
  const CalculationEngine();
  double evaluate(String input, {bool degrees = true}) {
    var source = input
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('π', 'pi');
    source = source.replaceAllMapped(
      RegExp(r'(?<![A-Za-z])sin\('),
      (m) => degrees ? 'sin(pi/180*' : 'sin(',
    );
    source = source.replaceAllMapped(
      RegExp(r'(?<![A-Za-z])cos\('),
      (m) => degrees ? 'cos(pi/180*' : 'cos(',
    );
    source = source.replaceAllMapped(
      RegExp(r'(?<![A-Za-z])tan\('),
      (m) => degrees ? 'tan(pi/180*' : 'tan(',
    );
    final parser = GrammarParser();
    final expression = parser.parse(source);
    final context = ContextModel()
      ..bindVariableName('pi', Number(math.pi))
      ..bindVariableName('e', Number(math.e));
    final num result = RealEvaluator(context, true).evaluate(expression);
    if (!result.isFinite) {
      throw const FormatException(
        'Result is outside the supported numeric range.',
      );
    }
    return result.toDouble();
  }
}

class UnitDefinition {
  const UnitDefinition(
    this.name,
    this.dimension,
    this.factor, {
    this.offset = 0,
  });
  final String name;
  final String dimension;

  /// Scale to base SI unit; temperature uses base = kelvin.
  final double factor;
  final double offset;
}

class UnitConverter {
  static const Map<String, UnitDefinition> units = {
    'Millimeter': UnitDefinition('Millimeter', 'length', .001),
    'Centimeter': UnitDefinition('Centimeter', 'length', .01),
    'Meter': UnitDefinition('Meter', 'length', 1),
    'Kilometer': UnitDefinition('Kilometer', 'length', 1000),
    'Inch': UnitDefinition('Inch', 'length', .0254),
    'Foot': UnitDefinition('Foot', 'length', .3048),
    'Mile': UnitDefinition('Mile', 'length', 1609.344),
    'Square meter': UnitDefinition('Square meter', 'area', 1),
    'Hectare': UnitDefinition('Hectare', 'area', 10000),
    'Acre': UnitDefinition('Acre', 'area', 4046.8564224),
    'Milliliter': UnitDefinition('Milliliter', 'volume', .001),
    'Liter': UnitDefinition('Liter', 'volume', 1),
    'Cubic meter': UnitDefinition('Cubic meter', 'volume', 1000),
    'Gram': UnitDefinition('Gram', 'mass', .001),
    'Kilogram': UnitDefinition('Kilogram', 'mass', 1),
    'Pound': UnitDefinition('Pound', 'mass', .45359237),
    'Celsius': UnitDefinition('Celsius', 'temperature', 1, offset: 273.15),
    'Fahrenheit': UnitDefinition(
      'Fahrenheit',
      'temperature',
      5 / 9,
      offset: 255.3722222222,
    ),
    'Kelvin': UnitDefinition('Kelvin', 'temperature', 1),
    'Second': UnitDefinition('Second', 'time', 1),
    'Minute': UnitDefinition('Minute', 'time', 60),
    'Hour': UnitDefinition('Hour', 'time', 3600),
    'Day': UnitDefinition('Day', 'time', 86400),
    'Meters/second': UnitDefinition('Meters/second', 'speed', 1),
    'Kilometers/hour': UnitDefinition('Kilometers/hour', 'speed', 1 / 3.6),
    'Miles/hour': UnitDefinition('Miles/hour', 'speed', .44704),
    'Byte': UnitDefinition('Byte', 'digital-decimal', 1),
    'Kilobyte': UnitDefinition('Kilobyte', 'digital-decimal', 1000),
    'Megabyte': UnitDefinition('Megabyte', 'digital-decimal', 1000000),
    'Kibibyte': UnitDefinition('Kibibyte', 'digital-binary', 1024),
    'Mebibyte': UnitDefinition('Mebibyte', 'digital-binary', 1048576),
  };

  static double convert(double value, String fromName, String toName) {
    final from = units[fromName], to = units[toName];
    if (from == null || to == null || from.dimension != to.dimension) {
      throw const FormatException(
        'Choose compatible units from the same category.',
      );
    }
    final base = value * from.factor + from.offset;
    return (base - to.offset) / to.factor;
  }
}
