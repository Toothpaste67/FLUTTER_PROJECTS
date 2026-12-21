import 'dart:math' as math;
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum GeometryMode { triangleSSS, triangleSAS, shape2D, solid3D, coordinate2Points }

enum Shape2DType { circle, rectangle, trapezoid, regularPolygon }

enum Solid3DType { sphere, cylinder, cone, rectangularPrism }

class GeometryInput {
  final GeometryMode mode;
  final double a;
  final double b;
  final double c;
  final double angleDeg;
  final Shape2DType shape2D;
  final Solid3DType solid3D;
  final int sides;
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const GeometryInput({
    required this.mode,
    this.a = 5,
    this.b = 6,
    this.c = 7,
    this.angleDeg = 60,
    this.shape2D = Shape2DType.circle,
    this.solid3D = Solid3DType.sphere,
    this.sides = 6,
    this.x1 = 1,
    this.y1 = 2,
    this.x2 = 4,
    this.y2 = 6,
  });
}

class GeometryTrigSolver extends BaseSolver<GeometryInput, String> {
  const GeometryTrigSolver();

  @override
  String get name => 'Geometry & Trigonometry Solver';

  @override
  String get baseFormulaLatex => r'c^2 = a^2 + b^2 - 2ab\cos C, \quad A = \sqrt{s(s-a)(s-b)(s-c)}';

  @override
  void validate(GeometryInput input) {
    if (input.mode == GeometryMode.triangleSSS) {
      if (input.a <= 0 || input.b <= 0 || input.c <= 0) {
        throw const SolverException('All side lengths must be positive.');
      }
      if (input.a + input.b <= input.c ||
          input.a + input.c <= input.b ||
          input.b + input.c <= input.a) {
        throw const SolverException('Triangle inequality violated: sum of any two sides must exceed the third.');
      }
    }
    if (input.mode == GeometryMode.triangleSAS && (input.angleDeg <= 0 || input.angleDeg >= 180)) {
      throw const SolverException('Included angle must be between 0° and 180°.');
    }
  }

  @override
  CalculationResult<String> compute(GeometryInput input) {
    return switch (input.mode) {
      GeometryMode.triangleSSS => _solveSSS(input.a, input.b, input.c),
      GeometryMode.triangleSAS => _solveSAS(input.a, input.b, input.angleDeg),
      GeometryMode.shape2D => _solve2D(input),
      GeometryMode.solid3D => _solve3D(input),
      GeometryMode.coordinate2Points => _solveCoords(input.x1, input.y1, input.x2, input.y2),
    };
  }

  CalculationResult<String> _solveSSS(double a, double b, double c) {
    final s = (a + b + c) / 2.0;
    final area = math.sqrt(s * (s - a) * (s - b) * (s - c));
    final angA = math.acos(((b * b + c * c - a * a) / (2 * b * c)).clamp(-1.0, 1.0)) * 180 / math.pi;
    final angB = math.acos(((a * a + c * c - b * b) / (2 * a * c)).clamp(-1.0, 1.0)) * 180 / math.pi;
    final angC = 180.0 - angA - angB;

    return CalculationResult(
      value: 'Area = ${NumberFormatter.format(area)}',
      formattedValue: 'Area: ${NumberFormatter.format(area)}, Angles: ${NumberFormatter.format(angA)}°, ${NumberFormatter.format(angB)}°, ${NumberFormatter.format(angC)}°',
      latexResult: '\\text{Area} = ${NumberFormatter.format(area)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Semiperimeter & Heron\'s Formula',
          explanation: 's = (a + b + c) / 2 = ${NumberFormatter.format(s)}.',
          latex: 'A = \\sqrt{s(s-a)(s-b)(s-c)} = ${NumberFormatter.format(area)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Law of Cosines for Interior Angles',
          explanation: 'Compute angles A, B, and C = 180° - A - B.',
          latex: 'A = ${NumberFormatter.format(angA)}^\\circ, \\ B = ${NumberFormatter.format(angB)}^\\circ, \\ C = ${NumberFormatter.format(angC)}^\\circ',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveSAS(double a, double b, double angleDeg) {
    final rad = angleDeg * math.pi / 180.0;
    final c = math.sqrt(a * a + b * b - 2 * a * b * math.cos(rad));
    final area = 0.5 * a * b * math.sin(rad);
    return CalculationResult(
      value: 'c = ${NumberFormatter.format(c)}, Area = ${NumberFormatter.format(area)}',
      formattedValue: 'Side c: ${NumberFormatter.format(c)}, Area: ${NumberFormatter.format(area)}',
      latexResult: 'c = ${NumberFormatter.format(c)}, \\quad \\text{Area} = ${NumberFormatter.format(area)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Law of Cosines for Opposite Side c',
          explanation: 'c = √(a² + b² - 2ab cos C).',
          latex: 'c = \\sqrt{$a^2 + $b^2 - 2($a)($b)\\cos($angleDeg^\\circ)} = ${NumberFormatter.format(c)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'SAS Area Formula',
          explanation: 'Area = ½ ab sin C.',
          latex: '\\text{Area} = \\frac{1}{2}($a)($b)\\sin($angleDeg^\\circ) = ${NumberFormatter.format(area)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solve2D(GeometryInput input) {
    late double area, perim;
    late String formula;
    switch (input.shape2D) {
      case Shape2DType.circle:
        area = math.pi * input.a * input.a;
        perim = 2 * math.pi * input.a;
        formula = 'A = \\pi r^2, \\quad C = 2\\pi r';
      case Shape2DType.rectangle:
        area = input.a * input.b;
        perim = 2 * (input.a + input.b);
        formula = 'A = l \\times w, \\quad P = 2(l + w)';
      case Shape2DType.trapezoid:
        area = 0.5 * (input.a + input.b) * input.c;
        perim = input.a + input.b + 2 * input.c;
        formula = 'A = \\frac{b_1 + b_2}{2} h';
      case Shape2DType.regularPolygon:
        final n = math.max(3, input.sides);
        area = (n * input.a * input.a) / (4 * math.tan(math.pi / n));
        perim = n * input.a;
        formula = 'A = \\frac{n s^2}{4\\tan(\\pi/n)}';
    }
    return CalculationResult(
      value: 'Area = ${NumberFormatter.format(area)}',
      formattedValue: 'Area: ${NumberFormatter.format(area)}, Perimeter: ${NumberFormatter.format(perim)}',
      latexResult: 'A = ${NumberFormatter.format(area)}, \\quad P = ${NumberFormatter.format(perim)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: '2D Mensuration Formula',
          explanation: 'Apply standard area and perimeter equations.',
          latex: formula,
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Evaluated Dimensions',
          explanation: 'Computed Area and Perimeter.',
          latex: 'A = ${NumberFormatter.format(area)}, \\quad P = ${NumberFormatter.format(perim)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solve3D(GeometryInput input) {
    late double vol, sa;
    late String formula;
    switch (input.solid3D) {
      case Solid3DType.sphere:
        vol = (4 / 3) * math.pi * math.pow(input.a, 3);
        sa = 4 * math.pi * input.a * input.a;
        formula = 'V = \\frac{4}{3}\\pi r^3, \\quad SA = 4\\pi r^2';
      case Solid3DType.cylinder:
        vol = math.pi * input.a * input.a * input.b;
        sa = 2 * math.pi * input.a * (input.a + input.b);
        formula = 'V = \\pi r^2 h, \\quad SA = 2\\pi r(r + h)';
      case Solid3DType.cone:
        final slant = math.sqrt(input.a * input.a + input.b * input.b);
        vol = (1 / 3) * math.pi * input.a * input.a * input.b;
        sa = math.pi * input.a * (input.a + slant);
        formula = 'V = \\frac{1}{3}\\pi r^2 h, \\quad SA = \\pi r(r + \\sqrt{r^2+h^2})';
      case Solid3DType.rectangularPrism:
        vol = input.a * input.b * input.c;
        sa = 2 * (input.a * input.b + input.b * input.c + input.a * input.c);
        formula = 'V = lwh, \\quad SA = 2(lw + wh + lh)';
    }
    return CalculationResult(
      value: 'Volume = ${NumberFormatter.format(vol)}',
      formattedValue: 'Volume: ${NumberFormatter.format(vol)}, Surface Area: ${NumberFormatter.format(sa)}',
      latexResult: 'V = ${NumberFormatter.format(vol)}, \\quad SA = ${NumberFormatter.format(sa)}',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: '3D Solid Formulas',
          explanation: 'Volume and total surface area formulas.',
          latex: formula,
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Final Volume & Surface Area',
          explanation: 'Substitute dimensions and evaluate.',
          latex: 'V = ${NumberFormatter.format(vol)}, \\quad SA = ${NumberFormatter.format(sa)}',
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveCoords(double x1, double y1, double x2, double y2) {
    final dx = x2 - x1;
    final dy = y2 - y1;
    final dist = math.sqrt(dx * dx + dy * dy);
    final mx = (x1 + x2) / 2.0;
    final my = (y1 + y2) / 2.0;
    final lineEq = dx.abs() < 1e-12
        ? 'x = ${NumberFormatter.format(x1)}'
        : () {
            final m = dy / dx;
            final b = y1 - m * x1;
            return 'y = ${NumberFormatter.format(m)}x ${b < 0 ? "-" : "+"} ${NumberFormatter.format(b.abs())}';
          }();

    return CalculationResult(
      value: 'd = ${NumberFormatter.format(dist)}',
      formattedValue: 'Distance: ${NumberFormatter.format(dist)}, Midpoint: (${NumberFormatter.format(mx)}, ${NumberFormatter.format(my)})',
      latexResult: 'd = ${NumberFormatter.format(dist)}, \\quad M = (${NumberFormatter.format(mx)}, ${NumberFormatter.format(my)})',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Euclidean Distance & Midpoint',
          explanation: 'd = √((x₂-x₁)² + (y₂-y₁)²), M = ((x₁+x₂)/2, (y₁+y₂)/2).',
          latex: 'd = ${NumberFormatter.format(dist)}, \\quad M = (${NumberFormatter.format(mx)}, ${NumberFormatter.format(my)})',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Line Equation',
          explanation: 'Slope-intercept equation passing through both points.',
          latex: lineEq,
          isFinal: true,
        ),
      ],
    );
  }
}