import '../../core/ast/ast_step_reducer.dart';
import '../../core/ast/expr_node.dart';
import '../../core/ast/expr_parser.dart';
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';

class ExpressionInput {
  final String expression;
  final bool isDegrees;

  const ExpressionInput({
    required this.expression,
    this.isDegrees = true,
  });
}

class ExpressionSolver extends BaseSolver<ExpressionInput, double> {
  const ExpressionSolver();

  @override
  String get name => 'Scientific Expression Solver';

  @override
  String get baseFormulaLatex => r'\text{PEMDAS / Order of Operations}';

  @override
  void validate(ExpressionInput input) {
    // ExprParser.parse throws SolverException on empty or invalid syntax
    ExprParser.parse(input.expression);
  }

  @override
  CalculationResult<double> compute(ExpressionInput input) {
    final ast = ExprParser.parse(input.expression);
    final reducer = AstStepReducer(isDegrees: input.isDegrees);
    final (value, steps) = reducer.reduceWithSteps(ast);
    final formatted = formatAstNumber(value);

    return CalculationResult<double>(
      value: value,
      formattedValue: formatted,
      latexResult: formatted,
      steps: steps,
    );
  }
}