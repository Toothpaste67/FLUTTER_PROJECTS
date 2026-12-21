import 'package:petitparser/petitparser.dart';
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';
import 'periodic_table_data.dart';

typedef AtomCounts = Map<String, int>;

class ChemicalFormulaParser {
  static final Parser<AtomCounts> _parser = _build();

  static AtomCounts parse(String formula) {
    final cleaned = formula.trim();
    if (cleaned.isEmpty) {
      throw const SolverException('Please enter a chemical formula (e.g. Ca(OH)2).');
    }
    final res = _parser.parse(cleaned);
    if (res is Failure) {
      throw SolverException('Invalid chemical formula near position ${res.position + 1}.');
    }
    return res.value;
  }

  static Parser<AtomCounts> _build() {
    final groupRef = undefined<AtomCounts>();
    final count = digit().plus().flatten().map(int.parse);

    final element = seq2(
      uppercase(),
      lowercase().star().flatten(),
    ).map((v) => '${v.$1}${v.$2}');

    final elementTerm = seq2(element, count.optional()).map((v) {
      final sym = v.$1;
      final n = v.$2 ?? 1;
      if (!PeriodicTableData.bySymbol.containsKey(sym)) {
        throw SolverException('Unknown chemical element symbol: "$sym".');
      }
      final AtomCounts entry = {sym: n};
      return entry;
    });

    final parenGroup = seq4(
      char('(').or(char('[')),
      groupRef,
      char(')').or(char(']')),
      count.optional(),
    ).map((v) {
      final mult = v.$4 ?? 1;
      return v.$2.map((k, val) => MapEntry(k, val * mult));
    });

    final unit = elementTerm.or(parenGroup);
    groupRef.set(unit.plus().map(_mergeMaps));

    final dot = char('·').or(char('*')).or(char('.'));
    final hydratePart = seq3(dot, count.optional(), groupRef).map((v) {
      final mult = v.$2 ?? 1;
      return v.$3.map((k, val) => MapEntry(k, val * mult));
    });

    return seq2(groupRef, hydratePart.star())
        .map((v) => _mergeMaps([v.$1, ...v.$2]))
        .end();
  }

  static AtomCounts _mergeMaps(List<dynamic> maps) {
    final AtomCounts out = {};
    for (final m in maps.cast<AtomCounts>()) {
      m.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
    }
    return out;
  }
}

class MolarMassInput {
  final String formula;
  const MolarMassInput(this.formula);
}

class MolarMassSolver extends BaseSolver<MolarMassInput, double> {
  const MolarMassSolver();

  @override
  String get name => 'Molar Mass & Composition Solver';

  @override
  String get baseFormulaLatex => r'M = \sum n_i \cdot A_r(E_i)';

  @override
  void validate(MolarMassInput input) {
    ChemicalFormulaParser.parse(input.formula);
  }

  @override
  CalculationResult<double> compute(MolarMassInput input) {
    final cleanedFormula = input.formula.trim();
    final counts = ChemicalFormulaParser.parse(cleanedFormula);
    double total = 0;
    final breakdownLines = <String>[];
    final percentComp = <String, String>{};

    counts.forEach((sym, qty) {
      final el = PeriodicTableData.bySymbol[sym]!;
      final sub = el.atomicMass * qty;
      total += sub;
      breakdownLines.add(
        '&\\text{$sym}: $qty \\times ${NumberFormatter.format(el.atomicMass)} = ${NumberFormatter.format(sub)}\\text{ g/mol}',
      );
    });

    counts.forEach((sym, qty) {
      final el = PeriodicTableData.bySymbol[sym]!;
      final pct = (el.atomicMass * qty / total) * 100.0;
      percentComp[sym] = '$sym: ${NumberFormatter.format(pct, decimals: 2)}%';
    });

    final ans = NumberFormatter.format(total);
    return CalculationResult<double>(
      value: total,
      formattedValue: '$ans g/mol',
      latexResult: 'M(\\text{$cleanedFormula}) = $ans\\text{ g/mol}',
      unit: 'g/mol',
      alternateRepresentations: percentComp,
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Parse Atom Counts',
          explanation: 'Expand nested parentheses and hydrates into total atom counts.',
          latex: counts.entries.map((e) => '${e.key}: ${e.value}').join(', \\quad '),
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Elemental Mass Contributions',
          explanation: 'Multiply each element count by its IUPAC atomic weight.',
          latex: r'\begin{aligned}' + breakdownLines.join(r' \\ ') + r'\end{aligned}',
        ),
        CalculationStep(
          stepNumber: 3,
          title: 'Total Molar Mass',
          explanation: 'Sum all elemental mass contributions.',
          latex: 'M = $ans\\text{ g/mol}',
          isFinal: true,
        ),
      ],
    );
  }
}