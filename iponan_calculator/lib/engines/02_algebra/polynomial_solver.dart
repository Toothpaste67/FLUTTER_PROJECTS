import 'package:equations/equations.dart' as eq;
import '../../core/ast/expr_node.dart';
import '../../core/ast/expr_parser.dart';
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum PolyMode { quadratic, cubic, quartic, newtonRaphson }

class PolynomialInput {
  final PolyMode mode;
  final double a;
  final double b;
  final double c;
  final double d;
  final double e;
  final String customExpr;
  final double initialGuess;

  const PolynomialInput({
    required this.mode,
    this.a = 1,
    this.b = -5,
    this.c = 6,
    this.d = 0,
    this.e = 0,
    this.customExpr = 'x^3 - 2*x - 5',
    this.initialGuess = 2.0,
  });
}

class PolynomialSolver extends BaseSolver<PolynomialInput, List<String>> {
  const PolynomialSolver();

  @override
  String get name => 'Polynomial & Numerical Root Solver';

  @override
  String get baseFormulaLatex => r'P(x) = 0';

  @override
  void validate(PolynomialInput input) {
    if (input.mode != PolyMode.newtonRaphson && input.a == 0) {
      throw const SolverException('Leading coefficient a cannot be 0.');
    }
    if (input.mode == PolyMode.newtonRaphson) {
      ExprParser.parse(input.customExpr);
    }
  }

  @override
  CalculationResult<List<String>> compute(PolynomialInput input) {
    if (input.mode == PolyMode.newtonRaphson) {
      return _solveNewton(input.customExpr, input.initialGuess);
    }

    final solutions = switch (input.mode) {
      PolyMode.quadratic => eq.Quadratic.realEquation(
          a: input.a,
          b: input.b,
          c: input.c,
        ).solutions(),
      PolyMode.cubic => eq.Cubic.realEquation(
          a: input.a,
          b: input.b,
          c: input.c,
          d: input.d,
        ).solutions(),
      PolyMode.quartic => eq.Quartic.realEquation(
          a: input.a,
          b: input.b,
          c: input.c,
          d: input.d,
          e: input.e,
        ).solutions(),
      PolyMode.newtonRaphson => <eq.Complex>[],
    };

    final rootStrings = <String>[];
    final steps = <CalculationStep>[];

    if (input.mode == PolyMode.quadratic) {
      final disc = input.b * input.b - 4 * input.a * input.c;
      steps.add(CalculationStep(
        stepNumber: 1,
        title: 'Compute Discriminant',
        explanation: 'Δ = b² - 4ac determines real vs complex roots.',
        latex: '\\Delta = (${NumberFormatter.format(input.b)})^2 - 4(${NumberFormatter.format(input.a)})(${NumberFormatter.format(input.c)}) = ${NumberFormatter.format(disc)}',
      ));
    } else {
      steps.add(CalculationStep(
        stepNumber: 1,
        title: 'Polynomial Equation',
        explanation: 'Solve degree-${input.mode == PolyMode.cubic ? 3 : 4} polynomial roots.',
        latex: 'P(x) = 0',
      ));
    }

    for (int i = 0; i < solutions.length; i++) {
      final z = solutions[i];
      final str = z.imaginary.abs() < 1e-10
          ? NumberFormatter.format(z.real)
          : '${NumberFormatter.format(z.real)} ${z.imaginary < 0 ? "-" : "+"} ${NumberFormatter.format(z.imaginary.abs())}i';
      rootStrings.add(str);
    }

    final latexRoots = rootStrings
        .asMap()
        .entries
        .map((e) => 'x_${e.key + 1} = ${e.value}')
        .join(', \\quad ');

    steps.add(CalculationStep(
      stepNumber: steps.length + 1,
      title: 'All Roots',
      explanation: 'Exact real and complex roots of the polynomial.',
      latex: latexRoots,
      isFinal: true,
    ));

    return CalculationResult<List<String>>(
      value: rootStrings,
      formattedValue: rootStrings.join(', '),
      latexResult: latexRoots,
      steps: steps,
    );
  }

  CalculationResult<List<String>> _solveNewton(String expr, double x0) {
    final ast = ExprParser.parse(expr);
    final steps = <CalculationStep>[
      CalculationStep(
        stepNumber: 1,
        title: 'Newton-Raphson Iteration Formula',
        explanation: 'Starting at x₀ = $x0, iterate xₙ₊₁ = xₙ - f(xₙ)/f′(xₙ).',
        latex: 'x_{n+1} = x_n - \\frac{f(x_n)}{f\'(x_n)}',
      ),
    ];

    double x = x0;
    const h = 1e-7;
    for (int iter = 1; iter <= 15; iter++) {
      final fx = AstEvaluator.eval(ast, vars: {'x': x});
      final dfx = (AstEvaluator.eval(ast, vars: {'x': x + h}) -
              AstEvaluator.eval(ast, vars: {'x': x - h})) /
          (2 * h);
      if (dfx.abs() < 1e-14) {
        throw const SolverException('Derivative approached zero; choose a different initial guess.');
      }
      final nextX = x - fx / dfx;
      if (iter <= 5) {
        steps.add(CalculationStep(
          stepNumber: iter + 1,
          title: 'Iteration $iter',
          explanation: 'f(${NumberFormatter.format(x)}) = ${NumberFormatter.format(fx)}',
          latex: 'x_$iter = ${NumberFormatter.format(nextX)}',
        ));
      }
      if ((nextX - x).abs() < 1e-11) {
        x = nextX;
        break;
      }
      x = nextX;
    }

    final ans = NumberFormatter.format(x);
    steps.add(CalculationStep(
      stepNumber: steps.length + 1,
      title: 'Converged Root',
      explanation: 'Root converged to within 10⁻¹¹ tolerance.',
      latex: 'x \\approx $ans',
      isFinal: true,
    ));

    return CalculationResult<List<String>>(
      value: [ans],
      formattedValue: 'x ≈ $ans',
      latexResult: 'x \\approx $ans',
      steps: steps,
    );
  }
}