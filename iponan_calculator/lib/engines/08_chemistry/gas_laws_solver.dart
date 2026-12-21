import 'dart:math' as math;
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';

enum GasVariable { pressure, volume, moles, temperature }

enum PressureUnit {
  atm('atm', r'\text{atm}', 1.0),
  kPa('kPa', r'\text{kPa}', 101.325),
  pa('Pa', r'\text{Pa}', 101325.0),
  bar('bar', r'\text{bar}', 1.01325),
  mmHg('mmHg', r'\text{mmHg}', 760.0),
  psi('psi', r'\text{psi}', 14.6959488);

  final String symbol;
  final String latex;
  final double perAtm;
  const PressureUnit(this.symbol, this.latex, this.perAtm);

  double toAtm(double value) => value / perAtm;
  double fromAtm(double atm) => atm * perAtm;
}

enum VolumeUnit {
  liters('L', r'\text{L}', 1.0),
  milliliters('mL', r'\text{mL}', 1000.0),
  cubicMeters('m³', r'\text{m}^3', 0.001),
  cubicCentimeters('cm³', r'\text{cm}^3', 1000.0);

  final String symbol;
  final String latex;
  final double perLiter;
  const VolumeUnit(this.symbol, this.latex, this.perLiter);

  double toLiters(double value) => value / perLiter;
  double fromLiters(double liters) => liters * perLiter;
}

enum AmountUnit {
  moles('mol', r'\text{mol}', 1.0),
  millimoles('mmol', r'\text{mmol}', 1000.0);

  final String symbol;
  final String latex;
  final double perMole;
  const AmountUnit(this.symbol, this.latex, this.perMole);

  double toMoles(double value) => value / perMole;
  double fromMoles(double moles) => moles * perMole;
}

enum TemperatureUnit {
  kelvin('K', r'\text{K}'),
  celsius('°C', r'^\circ\text{C}'),
  fahrenheit('°F', r'^\circ\text{F}');

  final String symbol;
  final String latex;
  const TemperatureUnit(this.symbol, this.latex);

  double toKelvin(double value) => switch (this) {
        TemperatureUnit.kelvin => value,
        TemperatureUnit.celsius => value + 273.15,
        TemperatureUnit.fahrenheit => (value - 32.0) * (5.0 / 9.0) + 273.15,
      };

  double fromKelvin(double k) => switch (this) {
        TemperatureUnit.kelvin => k,
        TemperatureUnit.celsius => k - 273.15,
        TemperatureUnit.fahrenheit => (k - 273.15) * (9.0 / 5.0) + 32.0,
      };
}

class IdealGasInput {
  final GasVariable target;
  final double? pressure;
  final PressureUnit pressureUnit;
  final double? volume;
  final VolumeUnit volumeUnit;
  final double? moles;
  final AmountUnit amountUnit;
  final double? temperature;
  final TemperatureUnit temperatureUnit;
  final int decimalPlaces;

  const IdealGasInput({
    required this.target,
    this.pressure,
    this.pressureUnit = PressureUnit.atm,
    this.volume,
    this.volumeUnit = VolumeUnit.liters,
    this.moles,
    this.amountUnit = AmountUnit.moles,
    this.temperature,
    this.temperatureUnit = TemperatureUnit.kelvin,
    this.decimalPlaces = 4,
  });
}

class IdealGasLawSolver extends BaseSolver<IdealGasInput, double> {
  static const double rConstant = 0.082057366;

  const IdealGasLawSolver();

  @override
  String get name => 'Ideal Gas Law Solver';

  @override
  String get baseFormulaLatex => r'PV = nRT';

  @override
  void validate(IdealGasInput input) {
    if (input.target != GasVariable.pressure) {
      if (input.pressure == null) {
        throw const SolverException('Pressure is required.', field: 'pressure');
      }
      if (input.pressure! <= 0) {
        throw const SolverException('Absolute pressure must be greater than 0.', field: 'pressure');
      }
    }
    if (input.target != GasVariable.volume) {
      if (input.volume == null) {
        throw const SolverException('Volume is required.', field: 'volume');
      }
      if (input.volume! <= 0) {
        throw const SolverException('Volume must be greater than 0.', field: 'volume');
      }
    }
    if (input.target != GasVariable.moles) {
      if (input.moles == null) {
        throw const SolverException('Amount of gas (n) is required.', field: 'moles');
      }
      if (input.moles! <= 0) {
        throw const SolverException('Amount of substance must be greater than 0.', field: 'moles');
      }
    }
    if (input.target != GasVariable.temperature) {
      if (input.temperature == null) {
        throw const SolverException('Temperature is required.', field: 'temperature');
      }
      if (input.temperatureUnit.toKelvin(input.temperature!) <= 0) {
        throw const SolverException('Temperature must be above absolute zero (0 K / -273.15 °C).', field: 'temperature');
      }
    }
  }

  @override
  CalculationResult<double> compute(IdealGasInput input) {
    final steps = <CalculationStep>[];
    int stepIndex = 1;

    final rearrangedLatex = switch (input.target) {
      GasVariable.pressure => r'PV = nRT \implies P = \frac{nRT}{V}',
      GasVariable.volume => r'PV = nRT \implies V = \frac{nRT}{P}',
      GasVariable.moles => r'PV = nRT \implies n = \frac{PV}{RT}',
      GasVariable.temperature => r'PV = nRT \implies T = \frac{PV}{nR}',
    };

    steps.add(CalculationStep(
      stepNumber: stepIndex++,
      title: 'Base & Rearranged Formula',
      explanation: 'Rearrange the Ideal Gas Law to isolate ${input.target.name}, using R = 0.08206 L·atm/(mol·K).',
      latex: rearrangedLatex,
    ));

    final conversionLines = <String>[];
    double? pAtm;
    if (input.target != GasVariable.pressure) {
      pAtm = input.pressureUnit.toAtm(input.pressure!);
      if (input.pressureUnit != PressureUnit.atm) {
        conversionLines.add('P = ${_fmt(input.pressure!)} ${input.pressureUnit.latex} \\div ${_fmt(input.pressureUnit.perAtm)} = ${_fmt(pAtm)} \\text{atm}');
      }
    }

    double? vLiters;
    if (input.target != GasVariable.volume) {
      vLiters = input.volumeUnit.toLiters(input.volume!);
      if (input.volumeUnit != VolumeUnit.liters) {
        conversionLines.add('V = ${_fmt(input.volume!)} ${input.volumeUnit.latex} \\div ${_fmt(input.volumeUnit.perLiter)} = ${_fmt(vLiters)} \\text{L}');
      }
    }

    double? nMoles;
    if (input.target != GasVariable.moles) {
      nMoles = input.amountUnit.toMoles(input.moles!);
      if (input.amountUnit != AmountUnit.moles) {
        conversionLines.add('n = ${_fmt(input.moles!)} ${input.amountUnit.latex} \\div ${_fmt(input.amountUnit.perMole)} = ${_fmt(nMoles)} \\text{mol}');
      }
    }

    double? tKelvin;
    if (input.target != GasVariable.temperature) {
      tKelvin = input.temperatureUnit.toKelvin(input.temperature!);
      if (input.temperatureUnit != TemperatureUnit.kelvin) {
        final formulaNote = input.temperatureUnit == TemperatureUnit.celsius
            ? '${_fmt(input.temperature!)} + 273.15'
            : '(${_fmt(input.temperature!)} - 32) \\times \\frac{5}{9} + 273.15';
        conversionLines.add('T = $formulaNote = ${_fmt(tKelvin)} \\text{K}');
      }
    }

    if (conversionLines.isNotEmpty) {
      steps.add(CalculationStep(
        stepNumber: stepIndex++,
        title: 'Unit Normalization',
        explanation: 'Convert input measurements into standard gas constant units (atm, L, mol, K).',
        latex: conversionLines.join(r' \\ '),
      ));
    }

    late double canonicalAnswer;
    late String substitutionLatex;
    late String intermediateLatex;

    switch (input.target) {
      case GasVariable.pressure:
        final numerator = nMoles! * rConstant * tKelvin!;
        canonicalAnswer = numerator / vLiters!;
        substitutionLatex = 'P = \\frac{(${_fmt(nMoles)}\\text{ mol})(0.08206\\text{ L}\\cdot\\text{atm}/(\\text{mol}\\cdot\\text{K}))(${_fmt(tKelvin)}\\text{ K})}{${_fmt(vLiters)}\\text{ L}}';
        intermediateLatex = 'P = \\frac{${_fmt(numerator)}}{${_fmt(vLiters)}} = ${_fmt(canonicalAnswer)}\\text{ atm}';
      case GasVariable.volume:
        final numerator = nMoles! * rConstant * tKelvin!;
        canonicalAnswer = numerator / pAtm!;
        substitutionLatex = 'V = \\frac{(${_fmt(nMoles)}\\text{ mol})(0.08206\\text{ L}\\cdot\\text{atm}/(\\text{mol}\\cdot\\text{K}))(${_fmt(tKelvin)}\\text{ K})}{${_fmt(pAtm)}\\text{ atm}}';
        intermediateLatex = 'V = \\frac{${_fmt(numerator)}}{${_fmt(pAtm)}} = ${_fmt(canonicalAnswer)}\\text{ L}';
      case GasVariable.moles:
        final numerator = pAtm! * vLiters!;
        final denominator = rConstant * tKelvin!;
        canonicalAnswer = numerator / denominator;
        substitutionLatex = 'n = \\frac{(${_fmt(pAtm)}\\text{ atm})(${_fmt(vLiters)}\\text{ L})}{(0.08206\\text{ L}\\cdot\\text{atm}/(\\text{mol}\\cdot\\text{K}))(${_fmt(tKelvin)}\\text{ K})}';
        intermediateLatex = 'n = \\frac{${_fmt(numerator)}}{${_fmt(denominator)}} = ${_fmt(canonicalAnswer)}\\text{ mol}';
      case GasVariable.temperature:
        final numerator = pAtm! * vLiters!;
        final denominator = nMoles! * rConstant;
        canonicalAnswer = numerator / denominator;
        substitutionLatex = 'T = \\frac{(${_fmt(pAtm)}\\text{ atm})(${_fmt(vLiters)}\\text{ L})}{(${_fmt(nMoles)}\\text{ mol})(0.08206\\text{ L}\\cdot\\text{atm}/(\\text{mol}\\cdot\\text{K}))}';
        intermediateLatex = 'T = \\frac{${_fmt(numerator)}}{${_fmt(denominator)}} = ${_fmt(canonicalAnswer)}\\text{ K}';
    }

    steps.add(CalculationStep(
      stepNumber: stepIndex++,
      title: 'Substitute Known Values',
      explanation: 'Plug the normalized values into the rearranged equation.',
      latex: substitutionLatex,
    ));

    steps.add(CalculationStep(
      stepNumber: stepIndex++,
      title: 'Intermediate Arithmetic',
      explanation: 'Evaluate the numerator and denominator before dividing.',
      latex: intermediateLatex,
    ));

    final (finalValue, unitSymbol, unitLatex, symbolVar, alternates) =
        _convertOutput(input, canonicalAnswer);

    final roundedStr = _round(finalValue, input.decimalPlaces);
    final finalLatex = '$symbolVar = $roundedStr\\ $unitLatex';

    steps.add(CalculationStep(
      stepNumber: stepIndex,
      title: 'Final Answer',
      explanation: 'Round to ${input.decimalPlaces} decimal places in $unitSymbol.',
      latex: finalLatex,
      isFinal: true,
    ));

    return CalculationResult<double>(
      value: finalValue,
      formattedValue: '$roundedStr $unitSymbol',
      latexResult: finalLatex,
      unit: unitSymbol,
      steps: steps,
      alternateRepresentations: alternates,
    );
  }

  (double, String, String, String, Map<String, String>) _convertOutput(
    IdealGasInput input,
    double canonicalValue,
  ) {
    final dp = input.decimalPlaces;
    switch (input.target) {
      case GasVariable.pressure:
        final out = input.pressureUnit.fromAtm(canonicalValue);
        final alts = {
          for (final u in PressureUnit.values)
            if (u != input.pressureUnit)
              u.symbol: '${_round(u.fromAtm(canonicalValue), dp)} ${u.symbol}',
        };
        return (out, input.pressureUnit.symbol, input.pressureUnit.latex, 'P', alts);
      case GasVariable.volume:
        final out = input.volumeUnit.fromLiters(canonicalValue);
        final alts = {
          for (final u in VolumeUnit.values)
            if (u != input.volumeUnit)
              u.symbol: '${_round(u.fromLiters(canonicalValue), dp)} ${u.symbol}',
        };
        return (out, input.volumeUnit.symbol, input.volumeUnit.latex, 'V', alts);
      case GasVariable.moles:
        final out = input.amountUnit.fromMoles(canonicalValue);
        final alts = {
          for (final u in AmountUnit.values)
            if (u != input.amountUnit)
              u.symbol: '${_round(u.fromMoles(canonicalValue), dp)} ${u.symbol}',
        };
        return (out, input.amountUnit.symbol, input.amountUnit.latex, 'n', alts);
      case GasVariable.temperature:
        final out = input.temperatureUnit.fromKelvin(canonicalValue);
        final alts = {
          for (final u in TemperatureUnit.values)
            if (u != input.temperatureUnit)
              u.symbol: '${_round(u.fromKelvin(canonicalValue), dp)} ${u.symbol}',
        };
        return (out, input.temperatureUnit.symbol, input.temperatureUnit.latex, 'T', alts);
    }
  }

  String _fmt(double v) {
    if (v == v.truncateToDouble() && v.abs() < 1e9) return v.toInt().toString();
    return v
        .toStringAsPrecision(6)
        .replaceAllMapped(RegExp(r'(\.\d*?[1-9])0+$'), (m) => m[1]!)
        .replaceAll(RegExp(r'\.0+$'), '');
  }

  String _round(double v, int decimals) {
    final factor = math.pow(10, decimals);
    final rounded = (v * factor).round() / factor;
    return rounded
        .toStringAsFixed(decimals)
        .replaceAllMapped(RegExp(r'(\.\d*?[1-9])0+$'), (m) => m[1]!)
        .replaceAll(RegExp(r'\.0+$'), '');
  }
}