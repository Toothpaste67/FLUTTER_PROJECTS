import 'dart:math' as math;
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum StatsMode { descriptive, combinatorics, normalDist, binomialDist, poissonDist, linearRegression }

class StatisticsInput {
  final StatsMode mode;
  final List<double> dataX;
  final List<double> dataY;
  final int n;
  final int r;
  final double mean;
  final double stdDev;
  final double xValue;
  final double probP;
  final double lambda;

  const StatisticsInput({
    required this.mode,
    this.dataX = const [10, 12, 15, 18, 22, 25],
    this.dataY = const [21, 25, 32, 35, 45, 51],
    this.n = 10,
    this.r = 3,
    this.mean = 0,
    this.stdDev = 1,
    this.xValue = 1.96,
    this.probP = 0.5,
    this.lambda = 3.0,
  });
}

class StatisticsSolver extends BaseSolver<StatisticsInput, String> {
  const StatisticsSolver();

  @override
  String get name => 'Probability, Statistics & Regression Solver';

  @override
  String get baseFormulaLatex => r'\bar{x} = \frac{1}{n}\sum x_i, \quad s = \sqrt{\frac{\sum(x_i-\bar{x})^2}{n-1}}';

  @override
  void validate(StatisticsInput input) {
    if (input.mode == StatsMode.descriptive && input.dataX.isEmpty) {
      throw const SolverException('Enter at least one data point.');
    }
    if (input.mode == StatsMode.combinatorics && (input.n < 0 || input.r < 0 || input.r > input.n)) {
      throw const SolverException('Require 0 ≤ r ≤ n.');
    }
    if (input.mode == StatsMode.normalDist && input.stdDev <= 0) {
      throw const SolverException('Standard deviation σ must be > 0.');
    }
    if (input.mode == StatsMode.linearRegression &&
        (input.dataX.length < 2 || input.dataX.length != input.dataY.length)) {
      throw const SolverException('X and Y datasets must have equal length ≥ 2.');
    }
  }

  @override
  CalculationResult<String> compute(StatisticsInput input) {
    return switch (input.mode) {
      StatsMode.descriptive => _solveDescriptive(input.dataX),
      StatsMode.combinatorics => _solveCombinatorics(input.n, input.r),
      StatsMode.normalDist => _solveNormal(input.xValue, input.mean, input.stdDev),
      StatsMode.binomialDist => _solveBinomial(input.n, input.r, input.probP),
      StatsMode.poissonDist => _solvePoisson(input.r, input.lambda),
      StatsMode.linearRegression => _solveRegression(input.dataX, input.dataY),
    };
  }

  CalculationResult<String> _solveDescriptive(List<double> raw) {
    final sorted = [...raw]..sort();
    final n = sorted.length;
    final sum = sorted.reduce((a, b) => a + b);
    final mean = sum / n;
    final median = n.isOdd ? sorted[n ~/ 2] : (sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2.0;

    final sqDiff = sorted.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b);
    final popVar = sqDiff / n;
    final sampleVar = n > 1 ? sqDiff / (n - 1) : 0.0;
    final sampleSd = math.sqrt(sampleVar);

    double percentile(double p) {
      final idx = p * (n - 1);
      final lo = idx.floor(), hi = idx.ceil();
      return sorted[lo] + (sorted[hi] - sorted[lo]) * (idx - lo);
    }

    final q1 = percentile(0.25);
    final q3 = percentile(0.75);
    final iqr = q3 - q1;

    return CalculationResult(
      value: 'Mean = ${NumberFormatter.format(mean)}, SD = ${NumberFormatter.format(sampleSd)}',
      formattedValue: 'Mean: ${NumberFormatter.format(mean)}, Median: ${NumberFormatter.format(median)}, s: ${NumberFormatter.format(sampleSd)}',
      latexResult: '\\bar{x} = ${NumberFormatter.format(mean)}, \\quad s = ${NumberFormatter.format(sampleSd)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Mean & Median (n = $n)',
          explanation: 'Sorted range: [${NumberFormatter.format(sorted.first)}, ${NumberFormatter.format(sorted.last)}].',
          latex: '\\bar{x} = \\frac{${NumberFormatter.format(sum)}}{$n} = ${NumberFormatter.format(mean)}, \\quad \\text{Median} = ${NumberFormatter.format(median)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Variance, Standard Deviation & IQR',
          explanation: 'Q1 = ${NumberFormatter.format(q1)}, Q3 = ${NumberFormatter.format(q3)}, IQR = ${NumberFormatter.format(iqr)}.',
          latex: 's = ${NumberFormatter.format(sampleSd)}, \\quad \\sigma = ${NumberFormatter.format(math.sqrt(popVar))}, \\quad \\text{IQR} = ${NumberFormatter.format(iqr)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveCombinatorics(int n, int r) {
    final nPr = _perm(n, r);
    final nCr = _comb(n, r);
    return CalculationResult(
      value: 'nPr = ${NumberFormatter.format(nPr)}, nCr = ${NumberFormatter.format(nCr)}',
      formattedValue: 'P($n,$r) = ${NumberFormatter.format(nPr)}, C($n,$r) = ${NumberFormatter.format(nCr)}',
      latexResult: '{}_{$n}P_{$r} = ${NumberFormatter.format(nPr)}, \\quad {}_{$n}C_{$r} = ${NumberFormatter.format(nCr)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Permutations (Order Matters)',
          explanation: 'nPr = n! / (n - r)!',
          latex: '{}_{$n}P_{$r} = \\frac{$n!}{(${n - r})!} = ${NumberFormatter.format(nPr)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Combinations (Order Ignored)',
          explanation: 'nCr = n! / (r!(n - r)!)',
          latex: '{}_{$n}C_{$r} = \\frac{$n!}{$r!(${n - r})!} = ${NumberFormatter.format(nCr)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveNormal(double x, double mu, double sigma) {
    final z = (x - mu) / sigma;
    final pdf = (1 / (sigma * math.sqrt(2 * math.pi))) * math.exp(-0.5 * z * z);
    final cdf = 0.5 * (1.0 + _erf(z / math.sqrt2));
    return CalculationResult(
      value: 'P(X ≤ $x) = ${NumberFormatter.format(cdf)}',
      formattedValue: 'CDF P(X ≤ $x) = ${NumberFormatter.format(cdf)}, z = ${NumberFormatter.format(z)}',
      latexResult: 'P(X \\le ${NumberFormatter.format(x)}) = ${NumberFormatter.format(cdf)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Standardize to Z-Score',
          explanation: 'z = (x - μ) / σ',
          latex: 'z = \\frac{${NumberFormatter.format(x)} - ${NumberFormatter.format(mu)}}{${NumberFormatter.format(sigma)}} = ${NumberFormatter.format(z)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Normal CDF & PDF',
          explanation: 'Cumulative probability Φ(z) and density f(x).',
          latex: 'P(X \\le ${NumberFormatter.format(x)}) = ${NumberFormatter.format(cdf)}, \\quad f(x) = ${NumberFormatter.format(pdf)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveBinomial(int n, int k, double p) {
    final pmf = _comb(n, k) * math.pow(p, k) * math.pow(1 - p, n - k);
    double cdf = 0;
    for (int i = 0; i <= k; i++) {
      cdf += _comb(n, i) * math.pow(p, i) * math.pow(1 - p, n - i);
    }
    return CalculationResult(
      value: 'P(X = $k) = ${NumberFormatter.format(pmf)}',
      formattedValue: 'P(X = $k) = ${NumberFormatter.format(pmf)}, P(X ≤ $k) = ${NumberFormatter.format(cdf)}',
      latexResult: 'P(X = $k) = ${NumberFormatter.format(pmf)}, \\quad P(X \\le $k) = ${NumberFormatter.format(cdf)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Binomial PMF & CDF',
          explanation: 'P(X = k) = C(n, k) pᵏ (1 - p)ⁿ⁻ᵏ.',
          latex: 'P(X = $k) = {}_{$n}C_{$k}(${NumberFormatter.format(p)})^{$k}(${NumberFormatter.format(1 - p)})^{${n - k}} = ${NumberFormatter.format(pmf)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solvePoisson(int k, double lambda) {
    double fact = 1;
    for (int i = 2; i <= k; i++) {
      fact *= i;
    }
    final pmf = math.pow(lambda, k) * math.exp(-lambda) / fact;
    return CalculationResult(
      value: 'P(X = $k) = ${NumberFormatter.format(pmf)}',
      formattedValue: 'P(X = $k) = ${NumberFormatter.format(pmf)}',
      latexResult: 'P(X = $k) = \\frac{${NumberFormatter.format(lambda)}^{$k} e^{-${NumberFormatter.format(lambda)}}}{$k!} = ${NumberFormatter.format(pmf)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Poisson Probability Mass Function',
          explanation: 'Evaluate P(X = k) = (λᵏ e⁻λ) / k!.',
          latex: 'P(X = $k) = ${NumberFormatter.format(pmf)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveRegression(List<double> xs, List<double> ys) {
    final n = xs.length;
    final meanX = xs.reduce((a, b) => a + b) / n;
    final meanY = ys.reduce((a, b) => a + b) / n;
    double sxx = 0, syy = 0, sxy = 0;
    for (int i = 0; i < n; i++) {
      final dx = xs[i] - meanX;
      final dy = ys[i] - meanY;
      sxx += dx * dx;
      syy += dy * dy;
      sxy += dx * dy;
    }
    final slope = sxy / sxx;
    final intercept = meanY - slope * meanX;
    final r = sxy / math.sqrt(sxx * syy);
    final r2 = r * r;

    final eqStr = 'y = ${NumberFormatter.format(slope)}x ${intercept < 0 ? "-" : "+"} ${NumberFormatter.format(intercept.abs())}';
    return CalculationResult(
      value: eqStr,
      formattedValue: '$eqStr (R² = ${NumberFormatter.format(r2)})',
      latexResult: '$eqStr, \\quad R^2 = ${NumberFormatter.format(r2)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Least-Squares Sums',
          explanation: 'Sxx = ${NumberFormatter.format(sxx)}, Sxy = ${NumberFormatter.format(sxy)}.',
          latex: 'b = \\frac{S_{xy}}{S_{xx}} = ${NumberFormatter.format(slope)}, \\quad a = \\bar{y} - b\\bar{x} = ${NumberFormatter.format(intercept)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Regression Equation & Fit',
          explanation: 'Correlation r = ${NumberFormatter.format(r)}, R² = ${NumberFormatter.format(r2)}.',
          latex: '$eqStr, \\quad r = ${NumberFormatter.format(r)}, \\quad R^2 = ${NumberFormatter.format(r2)}',
          isFinal: true,
        ),
      ],
    );
  }

  double _perm(int n, int r) {
    double res = 1;
    for (int i = 0; i < r; i++) {
      res *= (n - i);
    }
    return res;
  }

  double _comb(int n, int r) {
    if (r > n - r) r = n - r;
    double res = 1;
    for (int i = 1; i <= r; i++) {
      res = res * (n - r + i) / i;
    }
    return res;
  }

  double _erf(double x) {
    final sign = x < 0 ? -1.0 : 1.0;
    final a = x.abs();
    final t = 1.0 / (1.0 + 0.3275911 * a);
    final y = 1.0 -
        (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t +
                0.254829592) *
            t *
            math.exp(-a * a);
    return sign * y;
  }
}