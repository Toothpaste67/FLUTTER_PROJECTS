import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';

enum BitwiseOp { convertOnly, and, or, xor, shl, shr }

class BaseNInput {
  final String operandA;
  final String operandB;
  final int inputRadix;
  final BitwiseOp op;

  const BaseNInput({
    required this.operandA,
    this.operandB = '1010',
    this.inputRadix = 10,
    this.op = BitwiseOp.convertOnly,
  });
}

class BaseNSolver extends BaseSolver<BaseNInput, int> {
  const BaseNSolver();

  @override
  String get name => 'Base-N & Bitwise Solver';

  @override
  String get baseFormulaLatex => r'N_{10} = \sum d_i \cdot b^i';

  @override
  void validate(BaseNInput input) {
    if (int.tryParse(input.operandA.trim(), radix: input.inputRadix) == null) {
      throw SolverException('Invalid base-${input.inputRadix} number: "${input.operandA}".');
    }
    if (input.op != BitwiseOp.convertOnly &&
        int.tryParse(input.operandB.trim(), radix: input.inputRadix) == null) {
      throw SolverException('Invalid second base-${input.inputRadix} operand: "${input.operandB}".');
    }
  }

  @override
  CalculationResult<int> compute(BaseNInput input) {
    final a = int.parse(input.operandA.trim(), radix: input.inputRadix);
    final b = input.op == BitwiseOp.convertOnly
        ? 0
        : int.parse(input.operandB.trim(), radix: input.inputRadix);

    final steps = <CalculationStep>[
      CalculationStep(
        stepNumber: 1,
        title: 'Parse Base-${input.inputRadix} Input',
        explanation: 'Convert input to decimal integer representation.',
        latex: input.op == BitwiseOp.convertOnly
            ? '(${input.operandA.toUpperCase()})_{${input.inputRadix}} = ${a}_{10}'
            : 'A = ${a}_{10}, \\quad B = ${b}_{10}',
      ),
    ];

    final res = switch (input.op) {
      BitwiseOp.convertOnly => a,
      BitwiseOp.and => a & b,
      BitwiseOp.or => a | b,
      BitwiseOp.xor => a ^ b,
      BitwiseOp.shl => a << b,
      BitwiseOp.shr => a >> b,
    };

    if (input.op != BitwiseOp.convertOnly) {
      steps.add(CalculationStep(
        stepNumber: 2,
        title: 'Binary Bitwise Operation (${input.op.name.toUpperCase()})',
        explanation: 'Apply bitwise ${input.op.name.toUpperCase()} across 2s-complement bits.',
        latex: '${a.toRadixString(2)}_2 \\ \\operatorname{${input.op.name.toUpperCase()}} \\ ${b.toRadixString(2)}_2 = ${res.toRadixString(2)}_2',
      ));
    }

    final hex = res.toRadixString(16).toUpperCase();
    final bin = res.toRadixString(2);
    final oct = res.toRadixString(8);

    steps.add(CalculationStep(
      stepNumber: steps.length + 1,
      title: 'Multi-Base Output',
      explanation: 'Decimal, Hexadecimal, Octal, and Binary representations.',
      latex: '${res}_{10} = \\text{0x}${hex}_{16} = ${bin}_2',
      isFinal: true,
    ));

    return CalculationResult<int>(
      value: res,
      formattedValue: '$res (0x$hex)',
      latexResult: '${res}_{10} = \\text{0x}${hex}_{16}',
      steps: steps,
      alternateRepresentations: {
        'DEC': '$res',
        'HEX': '0x$hex',
        'OCT': '0o$oct',
        'BIN': '0b$bin',
      },
    );
  }
}