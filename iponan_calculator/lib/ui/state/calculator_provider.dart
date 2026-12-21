import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/calculation_result.dart';
import '../../engines/07_physics/physics_solver.dart';
import '../../engines/08_chemistry/chemistry_suite_solver.dart';
import '../../engines/08_chemistry/gas_laws_solver.dart';
import '../../engines/09_converters/unit_converter_solver.dart';

class HistoryEntry {
  final String domain;
  final String subTool;
  final String inputSummary;
  final CalculationResult<dynamic> result;
  final DateTime timestamp;

  const HistoryEntry({
    required this.domain,
    required this.subTool,
    required this.inputSummary,
    required this.result,
    required this.timestamp,
  });
}

class CalculatorState {
  final int domainIndex;
  final int subToolIndex;
  final bool isDegrees;
  final UnitCategory unitCat;
  final String fromUnit;
  final String toUnit;
  final PhysicsTopic physTopic;
  final ChemTopic chemTopic;
  final GasVariable gasTarget;
  final CalculationResult<dynamic>? result;
  final String? error;
  final List<HistoryEntry> history;

  const CalculatorState({
    this.domainIndex = 0,
    this.subToolIndex = 0,
    this.isDegrees = true,
    this.unitCat = UnitCategory.length,
    this.fromUnit = 'km',
    this.toUnit = 'mi',
    this.physTopic = PhysicsTopic.suvatKinematics,
    this.chemTopic = ChemTopic.weakAcidPh,
    this.gasTarget = GasVariable.pressure,
    this.result,
    this.error,
    this.history = const [],
  });

  CalculatorState copyWith({
    int? domainIndex,
    int? subToolIndex,
    bool? isDegrees,
    UnitCategory? unitCat,
    String? fromUnit,
    String? toUnit,
    PhysicsTopic? physTopic,
    ChemTopic? chemTopic,
    GasVariable? gasTarget,
    CalculationResult<dynamic>? result,
    bool clearResult = false,
    String? error,
    bool clearError = false,
    List<HistoryEntry>? history,
  }) {
    return CalculatorState(
      domainIndex: domainIndex ?? this.domainIndex,
      subToolIndex: subToolIndex ?? this.subToolIndex,
      isDegrees: isDegrees ?? this.isDegrees,
      unitCat: unitCat ?? this.unitCat,
      fromUnit: fromUnit ?? this.fromUnit,
      toUnit: toUnit ?? this.toUnit,
      physTopic: physTopic ?? this.physTopic,
      chemTopic: chemTopic ?? this.chemTopic,
      gasTarget: gasTarget ?? this.gasTarget,
      result: clearResult ? null : (result ?? this.result),
      error: clearError ? null : (error ?? this.error),
      history: history ?? this.history,
    );
  }
}

class CalculatorNotifier extends Notifier<CalculatorState> {
  @override
  CalculatorState build() => const CalculatorState();

  void setDomain(int index) {
    state = state.copyWith(
      domainIndex: index,
      subToolIndex: 0,
      clearResult: true,
      clearError: true,
    );
  }

  void setSubTool(int index) {
    state = state.copyWith(
      subToolIndex: index,
      clearResult: true,
      clearError: true,
    );
  }

  void toggleDegrees() {
    state = state.copyWith(isDegrees: !state.isDegrees);
  }

  void setUnitCategory(UnitCategory cat, String from, String to) {
    state = state.copyWith(
      unitCat: cat,
      fromUnit: from,
      toUnit: to,
      clearResult: true,
      clearError: true,
    );
  }

  void setFromUnit(String unit) {
    state = state.copyWith(fromUnit: unit);
  }

  void setToUnit(String unit) {
    state = state.copyWith(toUnit: unit);
  }

  void setPhysicsTopic(PhysicsTopic topic) {
    state = state.copyWith(physTopic: topic);
  }

  void setChemTopic(ChemTopic topic) {
    state = state.copyWith(chemTopic: topic);
  }

  void setGasTarget(GasVariable target) {
    state = state.copyWith(gasTarget: target);
  }

  void setResult(
    CalculationResult<dynamic> result, {
    required String domain,
    required String subTool,
    required String inputSummary,
  }) {
    final entry = HistoryEntry(
      domain: domain,
      subTool: subTool,
      inputSummary: inputSummary,
      result: result,
      timestamp: DateTime.now(),
    );
    final updatedHistory = [entry, ...state.history].take(30).toList();
    state = state.copyWith(
      result: result,
      clearError: true,
      history: updatedHistory,
    );
  }

  void setError(String error) {
    state = state.copyWith(error: error, clearResult: true);
  }

  void clearResult() {
    state = state.copyWith(clearResult: true, clearError: true);
  }

  void restoreHistory(HistoryEntry entry) {
    state = state.copyWith(result: entry.result, clearError: true);
  }

  void clearHistory() {
    state = state.copyWith(history: const []);
  }
}

final calculatorProvider =
    NotifierProvider<CalculatorNotifier, CalculatorState>(
  CalculatorNotifier.new,
);
