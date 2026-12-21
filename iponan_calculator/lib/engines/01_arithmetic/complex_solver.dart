import 'dart:math' as math;
import 'package:complex/complex.dart';
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum ComplexOp { toPolar, add, subtract, multiply, divide }

class ComplexInput {
  final ComplexOp op;
  final double real1;
  final double imag1;
  final double real2;
  final double imag2;
  final bool angleInDegrees;

  const ComplexInput({
    required this.op,
    this.real1 = 3,
    this.imag1 = 4,
    this.real2 = 1,
    this.imag2 = -2,
    this.angleInDegrees = true,
  });
}

class ComplexSolver extends BaseSolver<ComplexInput, Complex> {
  const ComplexSolver();

  @override
  String get name => 'Complex Number Solver';

  @override
  String get baseFormulaLatex => r'z = a + bi = r\angle\theta';

  @override
  void validate(ComplexInput input) {
    if (input.op == ComplexOp.divide && input.real2 == 0 && input.imag2 == 0) {
      throw const SolverException('Cannot divide by 0 + 0i.');
    }
  }

  @override
  CalculationResult<Complex> compute(ComplexInput input) {
    final z1 = Complex(input.real1, input.imag1);
    final z2 = Complex(input.real2, input.imag2);
    final factor = input.angleInDegrees ? (180.0 / math.pi) : 1.0;
    final unit = input.angleInDegrees ? r'^\circ' : r'\text{ rad}';

    final res = switch (input.op) {
      ComplexOp.toPolar => z1,
      ComplexOp.add => z1 + z2,
      ComplexOp.subtract => z1 - z2,
      ComplexOp.multiply => z1 * z2,
      ComplexOp.divide => z1 / z2,
    };

    final r = res.abs();
    final theta = res.argument() * factor;
    final rectStr = _fmtComplex(res);
    final polarStr = '${NumberFormatter.format(r)}\\angle ${NumberFormatter.format(theta)}$unit';

    return CalculationResult<Complex>(
      value: res,
      formattedValue: rectStr,
      latexResult: input.op == ComplexOp.toPolar ? polarStr : rectStr,
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Complex Inputs',
          explanation: 'Express operands in rectangular form a + bi.',
          latex: input.op == ComplexOp.toPolar
              ? 'z = ${_fmtComplex(z1)}'
              : 'z_1 = ${_fmtComplex(z1)}, \\quad z_2 = ${_fmtComplex(z2)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Compute Magnitude & Phase',
          explanation: 'r = √(a² + b²) and θ = atan2(b, a).',
          latex: 'r = ${NumberFormatter.format(r)}, \\quad \\theta = ${NumberFormatter.format(theta)}$unit',
        ),
        CalculationStep(
          stepNumber: 3,
          title: 'Final Result',
          explanation: 'Rectangular and Polar forms.',
          latex: '$rectStr = $polarStr',
          isFinal: true,
        ),
      ],
      alternateRepresentations: {
        'Rectangular': rectStr,
        'Polar': '${NumberFormatter.format(r)} ∠ ${NumberFormatter.format(theta)}${input.angleInDegrees ? "°" : " rad"}',
        'Conjugate': _fmtComplex(res.conjugate()),
      },
    );
  }

  String _fmtComplex(Complex z) {
    final a = NumberFormatter.format(z.real);
    final bAbs = NumberFormatter.format(z.imaginary.abs());
    final sign = z.imaginary < 0 ? '-' : '+';
    return '$a $sign ${bAbs}i';
  }
}