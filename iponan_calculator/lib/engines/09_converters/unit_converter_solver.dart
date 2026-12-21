import 'package:units_converter/units_converter.dart';
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/utils/number_formatter.dart';

enum UnitCategory { length, mass, volume, temperature, pressure, energy, power, speed, data }

class UnitConvertInput {
  final UnitCategory category;
  final double value;
  final String fromUnit;
  final String toUnit;

  const UnitConvertInput({
    required this.category,
    required this.value,
    required this.fromUnit,
    required this.toUnit,
  });
}

class UnitConverterSolver extends BaseSolver<UnitConvertInput, double> {
  const UnitConverterSolver();

  static const Map<UnitCategory, Map<String, double>> linearFactorsToBase = {
    UnitCategory.length: {'m': 1.0, 'km': 1000.0, 'cm': 0.01, 'mm': 0.001, 'in': 0.0254, 'ft': 0.3048, 'yd': 0.9144, 'mi': 1609.344},
    UnitCategory.mass: {'kg': 1.0, 'g': 0.001, 'mg': 1e-6, 'lb': 0.45359237, 'oz': 0.028349523125, 't': 1000.0},
    UnitCategory.volume: {'L': 1.0, 'mL': 0.001, 'm³': 1000.0, 'gal (US)': 3.785411784, 'fl oz': 0.0295735296},
    UnitCategory.pressure: {'Pa': 1.0, 'kPa': 1000.0, 'bar': 100000.0, 'atm': 101325.0, 'mmHg': 133.322387, 'psi': 6894.75729},
    UnitCategory.energy: {'J': 1.0, 'kJ': 1000.0, 'cal': 4.184, 'kcal': 4184.0, 'Wh': 3600.0, 'kWh': 3.6e6, 'eV': 1.602176634e-19},
    UnitCategory.power: {'W': 1.0, 'kW': 1000.0, 'MW': 1e6, 'hp': 745.699872},
    UnitCategory.speed: {'m/s': 1.0, 'km/h': 1 / 3.6, 'mph': 0.44704, 'knot': 0.514444},
    UnitCategory.data: {'B': 1.0, 'KB': 1024.0, 'MB': 1048576.0, 'GB': 1073741824.0, 'TB': 1099511627776.0},
  };

  static List<String> unitsFor(UnitCategory cat) => cat == UnitCategory.temperature
      ? ['°C', '°F', 'K']
      : linearFactorsToBase[cat]!.keys.toList();

  @override
  String get name => 'Universal Unit Converter';

  @override
  String get baseFormulaLatex => r'x_{\text{target}} = x_{\text{source}} \times \frac{f_{\text{source}}}{f_{\text{target}}}';

  @override
  void validate(UnitConvertInput input) {}

  @override
  CalculationResult<double> compute(UnitConvertInput input) {
    if (input.category == UnitCategory.temperature) {
      final temp = Temperature()..convert(_toTempEnum(input.fromUnit), input.value);
      final out = switch (input.toUnit) {
        '°C' => temp.celsius.value!,
        '°F' => temp.fahrenheit.value!,
        _ => temp.kelvin.value!,
      };
      final fmt = NumberFormatter.format(out);
      return CalculationResult<double>(
        value: out,
        formattedValue: '$fmt ${input.toUnit}',
        latexResult: '${NumberFormatter.format(input.value)}\\text{ ${input.fromUnit}} = $fmt\\text{ ${input.toUnit}}',
        unit: input.toUnit,
        steps: [
          CalculationStep(
            stepNumber: 1,
            title: 'Temperature Scale Conversion',
            explanation: 'Convert ${input.fromUnit} to ${input.toUnit}.',
            latex: '${NumberFormatter.format(input.value)}\\text{ ${input.fromUnit}} = $fmt\\text{ ${input.toUnit}}',
            isFinal: true,
          ),
        ],
      );
    }

    final table = linearFactorsToBase[input.category]!;
    final prop = SimpleCustomProperty(table)..convert(input.fromUnit, input.value);
    final out = prop.getUnit(input.toUnit).value!;
    final fmt = NumberFormatter.format(out);

    return CalculationResult<double>(
      value: out,
      formattedValue: '$fmt ${input.toUnit}',
      latexResult: '$fmt\\text{ ${input.toUnit}}',
      unit: input.toUnit,
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Conversion Ratio',
          explanation: 'Multiply by ratio of base SI factors.',
          latex: '${NumberFormatter.format(input.value)}\\text{ ${input.fromUnit}} \\times \\frac{${table[input.fromUnit]}}{${table[input.toUnit]}} = $fmt\\text{ ${input.toUnit}}',
          isFinal: true,
        ),
      ],
    );
  }

  TEMPERATURE _toTempEnum(String u) => switch (u) {
        '°C' => TEMPERATURE.celsius,
        '°F' => TEMPERATURE.fahrenheit,
        _ => TEMPERATURE.kelvin,
      };
}