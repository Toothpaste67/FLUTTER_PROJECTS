import 'calculation_result.dart';

abstract class BaseSolver<TInput, TOutput> {
  const BaseSolver();

  String get name;
  String get baseFormulaLatex;

  void validate(TInput input);
  CalculationResult<TOutput> compute(TInput input);

  CalculationResult<TOutput> solve(TInput input) {
    validate(input);
    return compute(input);
  }
}