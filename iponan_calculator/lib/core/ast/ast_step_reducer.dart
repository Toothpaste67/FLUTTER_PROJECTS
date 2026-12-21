import 'dart:math' as math;
import '../models/calculation_step.dart';
import '../models/solver_exception.dart';
import 'expr_node.dart';

class _StepOutcome {
  final ExprNode nextTree;
  final String title;
  final String explanation;

  const _StepOutcome(this.nextTree, this.title, this.explanation);
}

class AstStepReducer {
  final bool isDegrees;

  const AstStepReducer({this.isDegrees = true});

  (double, List<CalculationStep>) reduceWithSteps(ExprNode root) {
    final steps = <CalculationStep>[
      CalculationStep(
        stepNumber: 1,
        title: 'Original Expression',
        explanation: 'Parse the expression following standard order of operations.',
        latex: root.toLatex(),
      ),
    ];

    ExprNode current = root;
    int stepNum = 2;

    while (!current.isAtomicNumber) {
      final outcome = _reduceOneStep(current);
      if (outcome == null) break;

      current = outcome.nextTree;
      final isDone = current.isAtomicNumber;

      steps.add(
        CalculationStep(
          stepNumber: stepNum++,
          title: outcome.title,
          explanation: outcome.explanation,
          latex: isDone ? '= ${current.toLatex()}' : current.toLatex(),
          isFinal: isDone,
        ),
      );
    }

    final finalVal = (current as NumberNode).value;
    if (steps.length == 1) {
      steps.add(
        CalculationStep(
          stepNumber: 2,
          title: 'Final Value',
          explanation: 'Expression is already a single constant.',
          latex: '= ${formatAstNumber(finalVal)}',
          isFinal: true,
        ),
      );
    }

    return (finalVal, steps);
  }

  _StepOutcome? _reduceOneStep(ExprNode node) {
    // 1. Named constant (pi, e) -> decimal value
    if (node is NumberNode && node.symbol != null) {
      final valStr = formatAstNumber(node.value);
      return _StepOutcome(
        NumberNode(node.value),
        'Substitute Constant',
        'Replace ${node.symbol} with its numerical value $valStr.',
      );
    }

    // 2. Parentheses
    if (node is ParenNode) {
      if (node.inner.isAtomicNumber) {
        return _StepOutcome(
          node.inner,
          'Simplify Parentheses',
          'Remove parentheses around ${node.inner.toLatex()}.',
        );
      }
      final sub = _reduceOneStep(node.inner)!;
      return _StepOutcome(ParenNode(sub.nextTree), sub.title, sub.explanation);
    }

    // 3. Function call
    if (node is FuncNode) {
      if (!node.arg.isAtomicNumber) {
        final sub = _reduceOneStep(node.arg)!;
        return _StepOutcome(
          FuncNode(node.name, sub.nextTree),
          sub.title,
          sub.explanation,
        );
      }
      final x = (node.arg as NumberNode).value;
      final res = _evalFunc(node.name, x);
      return _StepOutcome(
        NumberNode(res),
        'Evaluate Function (${node.name})',
        'Compute ${node.toLatex()} = ${formatAstNumber(res)}.',
      );
    }

    // 4. Unary prefix (-x, +x)
    if (node is UnaryPrefixNode) {
      if (!node.operand.isAtomicNumber) {
        final sub = _reduceOneStep(node.operand)!;
        return _StepOutcome(
          UnaryPrefixNode(node.op, sub.nextTree),
          sub.title,
          sub.explanation,
        );
      }
      final x = (node.operand as NumberNode).value;
      final res = node.op == '-' ? -x : x;
      return _StepOutcome(
        NumberNode(res),
        'Apply Unary Sign',
        'Evaluate ${node.toLatex()} = ${formatAstNumber(res)}.',
      );
    }

    // 5. Unary postfix (x!, x%)
    if (node is UnaryPostfixNode) {
      if (!node.operand.isAtomicNumber) {
        final sub = _reduceOneStep(node.operand)!;
        return _StepOutcome(
          UnaryPostfixNode(sub.nextTree, node.op),
          sub.title,
          sub.explanation,
        );
      }
      final x = (node.operand as NumberNode).value;
      final res = node.op == '!' ? computeFactorial(x) : x / 100.0;
      return _StepOutcome(
        NumberNode(res),
        node.op == '!' ? 'Evaluate Factorial' : 'Convert Percentage',
        'Evaluate ${node.toLatex()} = ${formatAstNumber(res)}.',
      );
    }

    // 6. Binary operation (left child -> right child -> self)
    if (node is BinaryNode) {
      if (!node.left.isAtomicNumber) {
        final sub = _reduceOneStep(node.left)!;
        return _StepOutcome(
          BinaryNode(sub.nextTree, node.op, node.right),
          sub.title,
          sub.explanation,
        );
      }
      if (!node.right.isAtomicNumber) {
        final sub = _reduceOneStep(node.right)!;
        return _StepOutcome(
          BinaryNode(node.left, node.op, sub.nextTree),
          sub.title,
          sub.explanation,
        );
      }

      final a = (node.left as NumberNode).value;
      final b = (node.right as NumberNode).value;
      final (res, opTitle) = _evalBinary(a, node.op, b);

      return _StepOutcome(
        NumberNode(res),
        opTitle,
        'Evaluate ${node.toLatex()} = ${formatAstNumber(res)}.',
      );
    }

    return null;
  }

  double _evalFunc(String name, double x) {
    final toRad = isDegrees ? (math.pi / 180.0) : 1.0;
    final fromRad = isDegrees ? (180.0 / math.pi) : 1.0;

    switch (name) {
      case 'sin':
        return cleanNearZero(math.sin(x * toRad));
      case 'cos':
        return cleanNearZero(math.cos(x * toRad));
      case 'tan':
        if (math.cos(x * toRad).abs() < 1e-12) {
          throw const SolverException('Tangent is undefined at this angle.');
        }
        return cleanNearZero(math.tan(x * toRad));
      case 'asin':
        if (x < -1 || x > 1) {
          throw const SolverException('asin input must be between -1 and 1.');
        }
        return math.asin(x) * fromRad;
      case 'acos':
        if (x < -1 || x > 1) {
          throw const SolverException('acos input must be between -1 and 1.');
        }
        return math.acos(x) * fromRad;
      case 'atan':
        return math.atan(x) * fromRad;
      case 'sqrt':
        if (x < 0) {
          throw const SolverException('Square root of a negative real number is undefined.');
        }
        return math.sqrt(x);
      case 'cbrt':
        return x < 0 ? -safePow(-x, 1 / 3) : safePow(x, 1 / 3);
      case 'ln':
        if (x <= 0) throw const SolverException('Natural log requires x > 0.');
        return math.log(x);
      case 'log':
        if (x <= 0) throw const SolverException('Logarithm requires x > 0.');
        return math.log(x) / math.ln10;
      case 'abs':
        return x.abs();
      case 'exp':
        return math.exp(x);
      default:
        throw SolverException('Unsupported function: $name');
    }
  }

  (double, String) _evalBinary(double a, String op, double b) {
    switch (op) {
      case '+':
        return (a + b, 'Add');
      case '-':
        return (a - b, 'Subtract');
      case '*':
        return (a * b, 'Multiply');
      case '/':
        if (b == 0) throw const SolverException('Division by zero is undefined.');
        return (a / b, 'Divide');
      case '^':
        final val = safePow(a, b);
        if (val.isNaN) {
          throw const SolverException('Invalid exponentiation (e.g. negative base with fractional power).');
        }
        return (val, 'Evaluate Exponent');
      default:
        throw SolverException('Unknown operator: $op');
    }
  }
}