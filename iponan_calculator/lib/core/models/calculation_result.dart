import 'package:equatable/equatable.dart';
import 'calculation_step.dart';

class CalculationResult<T> extends Equatable {
  final T value;
  final String formattedValue;
  final String latexResult;
  final String? unit;
  final List<CalculationStep> steps;
  final Map<String, String> alternateRepresentations;

  const CalculationResult({
    required this.value,
    required this.formattedValue,
    required this.latexResult,
    this.unit,
    required this.steps,
    this.alternateRepresentations = const {},
  });

  @override
  List<Object?> get props => [
        value,
        formattedValue,
        latexResult,
        unit,
        steps,
        alternateRepresentations,
      ];
}