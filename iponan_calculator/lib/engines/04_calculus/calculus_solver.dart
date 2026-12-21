import '../../core/ast/expr_node.dart';
import '../../core/ast/expr_parser.dart';
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum CalculusMode { derivative, definiteIntegral, numericalLimit, taylorSeries }

class CalculusInput {
  final CalculusMode mode;
  final String expr;
  final double pointA;
  final double upperB;
  final int subIntervals;
  final int taylorDegree;
  final double evalAtX;

  const CalculusInput({
    required this.mode,
    this.expr = 'x^3 - 2*x + 1',
    this.pointA = 0,
    this.upperB = 2,
    this.subIntervals = 100,
    this.taylorDegree = 4,
    this.evalAtX = 0.5,
  });
}

class CalculusSolver extends BaseSolver<CalculusInput, double> {
  const CalculusSolver();

  @override
  String get name => 'Numerical Calculus Solver';

  @override
  String get baseFormulaLatex => r"\frac{d}{dx}f(x), \quad \int_a^b f(x)\,dx, \quad \lim_{x\to c}f(x)";

  @override
  void validate(CalculusInput input) {
    ExprParser.parse(input.expr);
    if (input.mode == CalculusMode.definiteIntegral && input.subIntervals < 2) {
      throw const SolverException('Subintervals must be >= 2.');
    }
    if (input.mode == CalculusMode.taylorSeries && (input.taylorDegree < 1 || input.taylorDegree > 8)) {
      throw const SolverException('Taylor degree must be between 1 and 8.');
    }
  }

  @override
  CalculationResult<double> compute(CalculusInput input) {
    final ast = ExprParser.parse(input.expr);
    double f(double x) => AstEvaluator.eval(ast, vars: {'x': x});

    switch (input.mode) {
      case CalculusMode.derivative:
        const h = 1e-5;
        final d1 = (-f(input.pointA + 2 * h) +
                8 * f(input.pointA + h) -
                8 * f(input.pointA - h) +
                f(input.pointA - 2 * h)) /
            (12 * h);
        final d2 = (f(input.pointA + h) - 2 * f(input.pointA) + f(input.pointA - h)) / (h * h);
        final aStr = NumberFormatter.format(input.pointA);
        final ans = NumberFormatter.format(d1);
        return CalculationResult<double>(
          value: d1,
          formattedValue: "f'($aStr) = $ans",
          latexResult: "f'($aStr) = $ans",
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: '5-Point Central Difference Formula',
              explanation: 'Evaluate high-accuracy numerical derivative around x = $aStr.',
              latex: r"f'(a) \approx \frac{-f(a+2h) + 8f(a+h) - 8f(a-h) + f(a-2h)}{12h}",
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'First & Second Derivatives',
              explanation: "f''($aStr) ≈ ${NumberFormatter.format(d2)}.",
              latex: "f'($aStr) = $ans, \\quad f''($aStr) = ${NumberFormatter.format(d2)}",
              isFinal: true,
            ),
          ],
        );

      case CalculusMode.definiteIntegral:
        final n = input.subIntervals.isEven ? input.subIntervals : input.subIntervals + 1;
        final a = input.pointA;
        final b = input.upperB;
        final h = (b - a) / n;
        double sum = f(a) + f(b);
        for (int i = 1; i < n; i++) {
          sum += (i.isOdd ? 4.0 : 2.0) * f(a + i * h);
        }
        final integral = (h / 3.0) * sum;
        final ans = NumberFormatter.format(integral);
        return CalculationResult<double>(
          value: integral,
          formattedValue: ans,
          latexResult: '\\int_{${NumberFormatter.format(a)}}^{${NumberFormatter.format(b)}} (${ast.toLatex()})\\,dx = $ans',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: "Composite Simpson's Rule (n = $n)",
              explanation: 'Partition [${NumberFormatter.format(a)}, ${NumberFormatter.format(b)}] with step h = ${NumberFormatter.format(h)}.',
              latex: r'\int_a^b f(x)\,dx \approx \frac{h}{3}\left[f(x_0) + 4\sum f(x_{\text{odd}}) + 2\sum f(x_{\text{even}}) + f(x_n)\right]',
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'Evaluated Definite Integral',
              explanation: 'Sum weighted parabolic segments.',
              latex: '= $ans',
              isFinal: true,
            ),
          ],
        );

      case CalculusMode.numericalLimit:
        final c = input.pointA;
        final left = f(c - 1e-6);
        final right = f(c + 1e-6);
        if ((left - right).abs() > 1e-2 || left.isNaN || right.isNaN) {
          throw const SolverException('Left-hand and right-hand limits do not converge to a finite value.');
        }
        final lim = (left + right) / 2.0;
        final ans = NumberFormatter.format(lim);
        return CalculationResult<double>(
          value: lim,
          formattedValue: ans,
          latexResult: '\\lim_{x \\to ${NumberFormatter.format(c)}} (${ast.toLatex()}) = $ans',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Two-Sided Approach Table',
              explanation: 'Evaluate f(c - 10⁻⁶) and f(c + 10⁻⁶).',
              latex: 'f(${NumberFormatter.format(c)}^-) = ${NumberFormatter.format(left)}, \\quad f(${NumberFormatter.format(c)}^+) = ${NumberFormatter.format(right)}',
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'Converged Limit',
              explanation: 'Both sides agree.',
              latex: '\\lim_{x \\to ${NumberFormatter.format(c)}} f(x) = $ans',
              isFinal: true,
            ),
          ],
        );

      case CalculusMode.taylorSeries:
        final a = input.pointA;
        final x = input.evalAtX;
        const h = 0.05;
        final terms = <String>[];
        double approx = 0;

        for (int k = 0; k <= input.taylorDegree; k++) {
          final dk = _nthDerivative(f, a, k, h);
          final fact = computeFactorial(k.toDouble());
          final coeff = dk / fact;
          approx += coeff * safePow(x - a, k.toDouble());
          if (coeff.abs() > 1e-9) {
            final cStr = NumberFormatter.format(coeff);
            final shift = a == 0 ? 'x' : '(x - ${NumberFormatter.format(a)})';
            terms.add(k == 0 ? cStr : '$cStr $shift^{$k}');
          }
        }

        final polyLatex = terms.isEmpty ? '0' : terms.join(' + ');
        final ans = NumberFormatter.format(approx);
        return CalculationResult<double>(
          value: approx,
          formattedValue: 'P(${NumberFormatter.format(x)}) ≈ $ans',
          latexResult: 'P_${input.taylorDegree}(${NumberFormatter.format(x)}) = $ans',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Taylor Polynomial Centered at a = ${NumberFormatter.format(a)}',
              explanation: 'Compute derivatives f⁽ᵏ⁾(a)/k! up to degree ${input.taylorDegree}.',
              latex: 'P_${input.taylorDegree}(x) = $polyLatex',
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'Evaluate at x = ${NumberFormatter.format(x)}',
              explanation: 'Substitute x into the Taylor polynomial.',
              latex: 'P_${input.taylorDegree}(${NumberFormatter.format(x)}) = $ans',
              isFinal: true,
            ),
          ],
        );
    }
  }

  double _nthDerivative(double Function(double) f, double x, int n, double h) {
    if (n == 0) return f(x);
    return (_nthDerivative(f, x + h, n - 1, h) - _nthDerivative(f, x - h, n - 1, h)) / (2 * h);
  }
}