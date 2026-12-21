import 'dart:math' as math;
import 'package:petitparser/petitparser.dart';
import '../models/solver_exception.dart';
import 'expr_node.dart';

class ExprParser {
  static final Parser<ExprNode> _parser = _buildParser();

  static ExprNode parse(String input) {
    final cleaned = input
        .trim()
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('π', 'pi');

    if (cleaned.isEmpty) {
      throw const SolverException('Please enter a mathematical expression.');
    }

    final result = _parser.parse(cleaned);
    if (result is Failure) {
      throw SolverException(
        'Syntax error near position ${result.position + 1}:${result.message}',
      );
    }
    return result.value;
  }

  static Parser<ExprNode> _buildParser() {
    final builder = ExpressionBuilder<ExprNode>();

    final decimalWithWhole = seq2(
      digit().plus(),
      seq2(char('.'), digit().plus()).optional(),
    );
    final leadingDotDecimal = seq2(char('.'), digit().plus());

    final numberParser = decimalWithWhole
        .or(leadingDotDecimal)
        .flatten()
        .trim()
        .map((s) => NumberNode(double.parse(s)));

    final piParser = 'pi'
        .toParser(ignoreCase: true)
        .trim()
        .map((_) => const NumberNode(math.pi, symbol: r'\pi'));
    final eParser = char('e')
        .trim()
        .map((_) => const NumberNode(math.e, symbol: 'e'));

    final varParser = pattern('xknt')
        .trim()
        .map((v) => VarNode(v));

    final funcNames = [
      'asin',
      'acos',
      'atan',
      'sqrt',
      'cbrt',
      'sin',
      'cos',
      'tan',
      'ln',
      'log',
      'abs',
      'exp',
    ].map((n) => n.toParser(ignoreCase: true)).toChoiceParser();

    final funcParser = seq4(
      funcNames.trim(),
      char('(').trim(),
      builder.loopback,
      char(')').trim(),
    ).map((values) => FuncNode(values.$1.toLowerCase(), values.$3));

    builder.primitive(
      [funcParser, piParser, numberParser, eParser, varParser].toChoiceParser(),
    );

    builder.group().wrapper(
          char('(').trim(),
          char(')').trim(),
          (_, ExprNode value, _) => ParenNode(value),
        );

    builder.group()
      ..postfix(char('!').trim(), (ExprNode a, _) => UnaryPostfixNode(a, '!'))
      ..postfix(char('%').trim(), (ExprNode a, _) => UnaryPostfixNode(a, '%'));

    builder.group().right(
          char('^').trim(),
          (ExprNode a, _, ExprNode b) => BinaryNode(a, '^', b),
        );

    builder.group()
      ..prefix(char('-').trim(), (_, ExprNode a) => UnaryPrefixNode('-', a))
      ..prefix(char('+').trim(), (_, ExprNode a) => UnaryPrefixNode('+', a));

    builder.group()
      ..left(char('*').trim(), (ExprNode a, _, ExprNode b) => BinaryNode(a, '*', b))
      ..left(char('/').trim(), (ExprNode a, _, ExprNode b) => BinaryNode(a, '/', b));

    builder.group()
      ..left(char('+').trim(), (ExprNode a, _, ExprNode b) => BinaryNode(a, '+', b))
      ..left(char('-').trim(), (ExprNode a, _, ExprNode b) => BinaryNode(a, '-', b));

    return builder.build().end();
  }
}