import 'dart:math' as math;
import '../models/solver_exception.dart';

sealed class ExprNode {
  const ExprNode();
  bool get isAtomicNumber => this is NumberNode && (this as NumberNode).symbol == null;
  String toLatex();
}

class NumberNode extends ExprNode {
  final double value;
  final String? symbol;
  const NumberNode(this.value, {this.symbol});
  @override
  String toLatex() => symbol ?? formatAstNumber(value);
}

class VarNode extends ExprNode {
  final String name;
  const VarNode(this.name);
  @override
  String toLatex() => name;
}

class ParenNode extends ExprNode {
  final ExprNode inner;
  const ParenNode(this.inner);
  @override
  String toLatex() => '(${inner.toLatex()})';
}

class UnaryPrefixNode extends ExprNode {
  final String op;
  final ExprNode operand;
  const UnaryPrefixNode(this.op, this.operand);
  @override
  String toLatex() => '$op${operand.toLatex()}';
}

class UnaryPostfixNode extends ExprNode {
  final ExprNode operand;
  final String op;
  const UnaryPostfixNode(this.operand, this.op);
  @override
  String toLatex() => op == '%' ? '${operand.toLatex()}\\%' : '${operand.toLatex()}!';
}

class FuncNode extends ExprNode {
  final String name;
  final ExprNode arg;
  const FuncNode(this.name, this.arg);
  @override
  String toLatex() {
    final inner = arg.toLatex();
    return switch (name) {
      'sqrt' => '\\sqrt{$inner}',
      'cbrt' => '\\sqrt[3]{$inner}',
      'abs' => '\\left|$inner\\right\vert{}', 'exp' => 'e^{$inner}',
      'asin' => '\\sin^{-1}($inner)',
      'acos' => '\\cos^{-1}($inner)',
      'atan' => '\\tan^{-1}($inner)',
      _ => '\\$name($inner)',
    };
  }
}

class BinaryNode extends ExprNode {
  final ExprNode left;
  final String op;
  final ExprNode right;
  const BinaryNode(this.left, this.op, this.right);
  @override
  String toLatex() {
    final l = left.toLatex();
    final r = right.toLatex();
    return switch (op) {
      '+' => '$l +$r',
      '-' => '$l -$r',
      '*' => '$l \\times$r',
      '/' => '\\frac{$l}{$r}',
      '^' => '{$l}^{$r}',
      _ => '$l $op$r',
    };
  }
}

class AstEvaluator {
  static double eval(
    ExprNode node, {
    Map<String, double> vars = const {},
    bool isDegrees = false,
  }) {
    final toRad = isDegrees ? (math.pi / 180.0) : 1.0;
    final fromRad = isDegrees ? (180.0 / math.pi) : 1.0;

    return switch (node) {
      NumberNode(:final value) => value,
      VarNode(:final name) => vars[name] ??
          (throw SolverException('Unknown variable "$name".')),
      ParenNode(:final inner) => eval(inner, vars: vars, isDegrees: isDegrees),
      UnaryPrefixNode(:final op, :final operand) => () {
          final v = eval(operand, vars: vars, isDegrees: isDegrees);
          return op == '-' ? -v : v;
        }(),
      UnaryPostfixNode(:final operand, :final op) => () {
          final v = eval(operand, vars: vars, isDegrees: isDegrees);
          return op == '!' ? computeFactorial(v) : v / 100.0;
        }(),
      FuncNode(:final name, :final arg) => () {
          final x = eval(arg, vars: vars, isDegrees: isDegrees);
          return switch (name) {
            'sin' => cleanNearZero(math.sin(x * toRad)),
            'cos' => cleanNearZero(math.cos(x * toRad)),
            'tan' => cleanNearZero(math.tan(x * toRad)),
            'asin' => math.asin(x) * fromRad,
            'acos' => math.acos(x) * fromRad,
            'atan' => math.atan(x) * fromRad,
            'sqrt' => math.sqrt(x),
            'cbrt' => x < 0 ? -safePow(-x, 1 / 3) : safePow(x, 1 / 3),
            'ln' => math.log(x),
            'log' => math.log(x) / math.ln10,
            'abs' => x.abs(),
            'exp' => math.exp(x),
            _ => throw SolverException('Unsupported function: $name'),
          };
        }(),
      BinaryNode(:final left, :final op, :final right) => () {
          final a = eval(left, vars: vars, isDegrees: isDegrees);
          final b = eval(right, vars: vars, isDegrees: isDegrees);
          return switch (op) {
            '+' => a + b,
            '-' => a - b,
            '*' => a * b,
            '/' => b == 0 ? throw const SolverException('Division by zero.') : a / b,
            '^' => safePow(a, b),
            _ => throw SolverException('Unknown operator: $op'),
          };
        }(),
    };
  }
}

String formatAstNumber(double v) {
  if (v.isNaN) return r'\text{NaN}';
  if (v.isInfinite) return v.isNegative ? r'-\infty' : r'\infty';
  if (v.abs() < 1e-12) return '0';
  if (v == v.truncateToDouble() && v.abs() < 1e12) return v.toInt().toString();
  if (v.abs() >= 1e12 || v.abs() < 1e-6) {
    return v.toStringAsExponential(6).replaceAll(RegExp(r'\.?0+e'), 'e');
  }
  final rounded = (v * 1e8).round() / 1e8;
  return rounded.toStringAsFixed(8).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
}

double cleanNearZero(double v) => v.abs() < 1e-12 ? 0.0 : v;

double computeFactorial(double n) {
  if (n < 0 || n != n.truncateToDouble() || n > 170) {
    throw const SolverException('Factorial requires an integer between 0 and 170.');
  }
  double result = 1;
  for (int i = 2; i <= n.toInt(); i++) {
    result *= i;
  }
  return result;
}

double safePow(double base, double exp) => math.pow(base, exp).toDouble();