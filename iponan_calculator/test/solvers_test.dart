import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iponan_calculator/core/models/solver_exception.dart';
import 'package:iponan_calculator/engines/01_arithmetic/expression_solver.dart';
import 'package:iponan_calculator/ui/state/calculator_provider.dart';

void main() {
  group('ExpressionSolver', () {
    const solver = ExpressionSolver();

    test('evaluates order of operations correctly', () {
      final result = solver.solve(
        const ExpressionInput(expression: '2 + 3 * 4'),
      );
      expect(result.value, 14.0);
      expect(result.steps, isNotEmpty);
    });

    test('evaluates parentheses and exponents', () {
      final result = solver.solve(
        const ExpressionInput(expression: '(2 + 3)^2'),
      );
      expect(result.value, 25.0);
    });

    test('throws SolverException on invalid syntax', () {
      expect(
        () => solver.solve(const ExpressionInput(expression: '2 + * 3')),
        throwsA(isA<SolverException>()),
      );
    });
  });

  group('CalculatorNotifier', () {
    test('records calculation history and clears it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const solver = ExpressionSolver();
      final res = solver.solve(const ExpressionInput(expression: '1 + 1'));

      container.read(calculatorProvider.notifier).setResult(
            res,
            domain: 'Arithmetic',
            subTool: 'Basic & Scientific Calculator',
            inputSummary: '1 + 1',
          );

      final state = container.read(calculatorProvider);
      expect(state.history.length, 1);
      expect(state.history.first.inputSummary, '1 + 1');

      container.read(calculatorProvider.notifier).clearHistory();
      expect(container.read(calculatorProvider).history, isEmpty);
    });
  });
}
