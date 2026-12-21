import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum NumberTheoryMode { gcfLcm, primeFactorization, simplifyFraction, decimalToFraction, percentage }

class NumberTheoryInput {
  final NumberTheoryMode mode;
  final int a;
  final int b;
  final double decimalValue;
  final double percentPart;
  final double percentWhole;

  const NumberTheoryInput({
    required this.mode,
    this.a = 48,
    this.b = 180,
    this.decimalValue = 0.375,
    this.percentPart = 25,
    this.percentWhole = 200,
  });
}

class NumberTheorySolver extends BaseSolver<NumberTheoryInput, String> {
  const NumberTheorySolver();

  @override
  String get name => 'Number Theory & Fractions Solver';

  @override
  String get baseFormulaLatex => r'\gcd(a,b) \cdot \operatorname{lcm}(a,b) = |a \cdot b|';

  @override
  void validate(NumberTheoryInput input) {
    if (input.mode == NumberTheoryMode.gcfLcm && (input.a == 0 || input.b == 0)) {
      throw const SolverException('Both integers must be non-zero for GCF/LCM.');
    }
    if (input.mode == NumberTheoryMode.primeFactorization && input.a < 2) {
      throw const SolverException('Enter an integer >= 2 for prime factorization.');
    }
    if (input.mode == NumberTheoryMode.simplifyFraction && input.b == 0) {
      throw const SolverException('Denominator cannot be zero.');
    }
    if (input.mode == NumberTheoryMode.percentage && input.percentWhole == 0) {
      throw const SolverException('Whole/base value cannot be zero.');
    }
  }

  @override
  CalculationResult<String> compute(NumberTheoryInput input) {
    switch (input.mode) {
      case NumberTheoryMode.gcfLcm:
        return _solveGcfLcm(input.a.abs(), input.b.abs());
      case NumberTheoryMode.primeFactorization:
        return _solvePrimes(input.a);
      case NumberTheoryMode.simplifyFraction:
        return _solveSimplifyFraction(input.a, input.b);
      case NumberTheoryMode.decimalToFraction:
        return _solveDecimalToFraction(input.decimalValue);
      case NumberTheoryMode.percentage:
        return _solvePercentage(input.percentPart, input.percentWhole);
    }
  }

  CalculationResult<String> _solveGcfLcm(int a, int b) {
    final steps = <CalculationStep>[];
    int x = a, y = b, stepNum = 1;
    while (y != 0) {
      final q = x ~/ y;
      final r = x % y;
      steps.add(CalculationStep(
        stepNumber: stepNum++,
        title: 'Euclidean Division Step',
        explanation: 'Divide $x by $y to get quotient $q and remainder $r.',
        latex: '$x = $y($q) + $r',
      ));
      x = y;
      y = r;
    }
    final gcf = x;
    final lcm = (a * b) ~/ gcf;
    steps.add(CalculationStep(
      stepNumber: stepNum++,
      title: 'Compute LCM from GCF',
      explanation: 'Divide the product |a × b| by the GCF ($gcf).',
      latex: '\\operatorname{lcm}($a, $b) = \\frac{$a \\times $b}{$gcf} = $lcm',
    ));
    final ans = '\\gcd = $gcf, \\quad \\operatorname{lcm} = $lcm';
    steps.add(CalculationStep(
      stepNumber: stepNum,
      title: 'Final Result',
      explanation: 'Greatest Common Factor and Least Common Multiple.',
      latex: ans,
      isFinal: true,
    ));
    return CalculationResult(
      value: 'GCF: $gcf, LCM: $lcm',
      formattedValue: 'GCF: $gcf, LCM: $lcm',
      latexResult: ans,
      steps: steps,
    );
  }

  CalculationResult<String> _solvePrimes(int n) {
    final steps = <CalculationStep>[];
    int rem = n, d = 2, stepNum = 1;
    final counts = <int, int>{};

    while (d * d <= rem) {
      while (rem % d == 0) {
        counts[d] = (counts[d] ?? 0) + 1;
        steps.add(CalculationStep(
          stepNumber: stepNum++,
          title: 'Divide by Prime $d',
          explanation: '$rem is divisible by $d.',
          latex: '\\frac{$rem}{$d} = ${rem ~/ d}',
        ));
        rem ~/= d;
      }
      d++;
    }
    if (rem > 1) {
      counts[rem] = (counts[rem] ?? 0) + 1;
      steps.add(CalculationStep(
        stepNumber: stepNum++,
        title: 'Remaining Prime Factor',
        explanation: '$rem is prime.',
        latex: '$rem \\text{ (prime)}',
      ));
    }

    final expr = counts.entries
        .map((e) => e.value == 1 ? '${e.key}' : '${e.key}^{${e.value}}')
        .join(r' \times ');
    final finalLatex = '$n = $expr';
    steps.add(CalculationStep(
      stepNumber: stepNum,
      title: 'Prime Factorization',
      explanation: 'Combine repeated prime factors into exponent form.',
      latex: finalLatex,
      isFinal: true,
    ));
    return CalculationResult(
      value: finalLatex,
      formattedValue: finalLatex,
      latexResult: finalLatex,
      steps: steps,
    );
  }

  CalculationResult<String> _solveSimplifyFraction(int num, int den) {
    int gcd(int a, int b) => b == 0 ? a : gcd(b, a % b);
    final sign = (num < 0) ^ (den < 0) ? -1 : 1;
    final a = num.abs(), b = den.abs();
    final g = gcd(a, b);
    final sNum = sign * (a ~/ g);
    final sDen = b ~/ g;
    final dec = num / den;

    final finalLatex = sDen == 1 ? '$sNum' : '\\frac{$sNum}{$sDen}';
    return CalculationResult(
      value: sDen == 1 ? '$sNum' : '$sNum/$sDen',
      formattedValue: sDen == 1 ? '$sNum' : '$sNum/$sDen',
      latexResult: finalLatex,
      alternateRepresentations: {'Decimal': NumberFormatter.format(dec)},
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Find GCF of Numerator & Denominator',
          explanation: 'Compute gcd($a, $b) = $g.',
          latex: '\\gcd($a, $b) = $g',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Divide Top & Bottom by GCF',
          explanation: 'Divide both terms by $g to reduce to lowest terms.',
          latex: '\\frac{$num \\div $g}{$den \\div $g} = $finalLatex',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveDecimalToFraction(double val) {
    const maxDen = 1000000;
    final sign = val < 0 ? -1 : 1;
    final x = val.abs();
    int h1 = 1, h2 = 0, k1 = 0, k2 = 1;
    double b = x;
    do {
      final a = b.floor();
      int aux = h1;
      h1 = a * h1 + h2;
      h2 = aux;
      aux = k1;
      k1 = a * k1 + k2;
      k2 = aux;
      if ((b - a).abs() < 1e-12) break;
      b = 1.0 / (b - a);
    } while ((x - h1 / k1).abs() > x * 1e-9 && k1 <= maxDen);

    final num = sign * h1;
    final finalLatex = k1 == 1 ? '$num' : '\\frac{$num}{$k1}';
    return CalculationResult(
      value: '$num/$k1',
      formattedValue: '$num/$k1',
      latexResult: finalLatex,
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Continued Fraction Rational Approximation',
          explanation: 'Find the lowest-denominator rational fraction matching $val.',
          latex: '$val \\approx $finalLatex',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solvePercentage(double part, double whole) {
    final pct = (part / whole) * 100.0;
    final fmt = NumberFormatter.format(pct);
    return CalculationResult(
      value: '$fmt%',
      formattedValue: '$fmt%',
      latexResult: '$fmt\\%',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Percentage Formula',
          explanation: 'Divide part by whole and multiply by 100%.',
          latex: '\\text{Percentage} = \\frac{\\text{Part}}{\\text{Whole}} \\times 100\\%',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Substitute & Evaluate',
          explanation: 'Compute ($part / $whole) × 100%.',
          latex: '\\frac{${NumberFormatter.format(part)}}{${NumberFormatter.format(whole)}} \\times 100\\% = $fmt\\%',
          isFinal: true,
        ),
      ],
    );
  }
}