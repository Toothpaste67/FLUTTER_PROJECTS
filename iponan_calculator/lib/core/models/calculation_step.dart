import 'package:equatable/equatable.dart';

class CalculationStep extends Equatable {
  final int stepNumber;
  final String title;
  final String explanation;
  final String latex;
  final bool isFinal;

  const CalculationStep({
    required this.stepNumber,
    required this.title,
    required this.explanation,
    required this.latex,
    this.isFinal = false,
  });

  @override
  List<Object?> get props => [stepNumber, title, explanation, latex, isFinal];
}