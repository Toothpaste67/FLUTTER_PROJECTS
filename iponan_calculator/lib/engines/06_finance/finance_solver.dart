import 'dart:math' as math;
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum FinanceMode { compoundInterest, loanPayment, marginBreakEven, dateDuration }

class FinanceInput {
  final FinanceMode mode;
  final double principal;
  final double annualRatePct;
  final double years;
  final int compoundsPerYear;
  final double sellingPrice;
  final double unitCost;
  final double fixedCosts;
  final DateTime? startDate;
  final DateTime? endDate;

  const FinanceInput({
    required this.mode,
    this.principal = 10000,
    this.annualRatePct = 6.5,
    this.years = 5,
    this.compoundsPerYear = 12,
    this.sellingPrice = 50,
    this.unitCost = 30,
    this.fixedCosts = 4000,
    this.startDate,
    this.endDate,
  });
}

class FinanceSolver extends BaseSolver<FinanceInput, String> {
  const FinanceSolver();

  @override
  String get name => 'Finance & Date Duration Solver';

  @override
  String get baseFormulaLatex => r'FV = PV\left(1 + \frac{r}{n}\right)^{nt}, \quad PMT = \frac{P \cdot i}{1 - (1+i)^{-N}}';

  @override
  void validate(FinanceInput input) {
    if (input.mode == FinanceMode.marginBreakEven && input.sellingPrice <= 0) {
      throw const SolverException('Selling price must be > 0.');
    }
    if (input.mode == FinanceMode.loanPayment && input.years <= 0) {
      throw const SolverException('Loan term must be > 0 years.');
    }
  }

  @override
  CalculationResult<String> compute(FinanceInput input) {
    switch (input.mode) {
      case FinanceMode.compoundInterest:
        final r = input.annualRatePct / 100.0;
        final n = input.compoundsPerYear;
        final fv = input.principal * math.pow(1 + r / n, n * input.years);
        final interest = fv - input.principal;
        return CalculationResult(
          value: 'FV = ${NumberFormatter.format(fv, decimals: 2)}',
          formattedValue: 'FV: ${NumberFormatter.format(fv, decimals: 2)}, Interest: ${NumberFormatter.format(interest, decimals: 2)}',
          latexResult: 'FV = ${NumberFormatter.format(fv, decimals: 2)}',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Compound Interest Formula',
              explanation: 'n = $n compounds/year, r = ${NumberFormatter.format(r)}.',
              latex: 'FV = ${NumberFormatter.format(input.principal)}\\left(1 + \\frac{${NumberFormatter.format(r)}}{$n}\\right)^{$n \\times ${NumberFormatter.format(input.years)}}',
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'Future Value & Total Interest',
              explanation: 'Total interest earned: ${NumberFormatter.format(interest, decimals: 2)}.',
              latex: 'FV = ${NumberFormatter.format(fv, decimals: 2)}, \\quad I = ${NumberFormatter.format(interest, decimals: 2)}',
              isFinal: true,
            ),
          ],
        );

      case FinanceMode.loanPayment:
        final months = (input.years * 12).round();
        final i = (input.annualRatePct / 100.0) / 12.0;
        final pmt = i == 0
            ? input.principal / months
            : (input.principal * i) / (1 - math.pow(1 + i, -months));
        final totalPaid = pmt * months;
        final totalInterest = totalPaid - input.principal;
        return CalculationResult(
          value: 'PMT = ${NumberFormatter.format(pmt, decimals: 2)}/mo',
          formattedValue: 'Monthly PMT: ${NumberFormatter.format(pmt, decimals: 2)}, Total Interest: ${NumberFormatter.format(totalInterest, decimals: 2)}',
          latexResult: 'PMT = ${NumberFormatter.format(pmt, decimals: 2)}/\\text{mo}',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Amortization Formula ($months months)',
              explanation: 'Monthly rate i = ${NumberFormatter.format(i * 100)}%.',
              latex: 'PMT = \\frac{P \\cdot i}{1 - (1 + i)^{-$months}}',
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'Monthly Payment & Total Cost',
              explanation: 'Total paid = ${NumberFormatter.format(totalPaid, decimals: 2)}, Total interest = ${NumberFormatter.format(totalInterest, decimals: 2)}.',
              latex: 'PMT = ${NumberFormatter.format(pmt, decimals: 2)}/\\text{mo}',
              isFinal: true,
            ),
          ],
        );

      case FinanceMode.marginBreakEven:
        final profitPerUnit = input.sellingPrice - input.unitCost;
        final marginPct = (profitPerUnit / input.sellingPrice) * 100.0;
        final markupPct = input.unitCost > 0 ? (profitPerUnit / input.unitCost) * 100.0 : 0.0;
        final beUnits = profitPerUnit > 0 ? (input.fixedCosts / profitPerUnit).ceil() : 0;
        return CalculationResult(
          value: 'Margin: ${NumberFormatter.format(marginPct, decimals: 2)}%, Break-Even: $beUnits units',
          formattedValue: 'Margin: ${NumberFormatter.format(marginPct, decimals: 2)}%, Markup: ${NumberFormatter.format(markupPct, decimals: 2)}%, Break-Even: $beUnits units',
          latexResult: '\\text{Margin} = ${NumberFormatter.format(marginPct, decimals: 2)}\\%, \\quad BE = $beUnits\\text{ units}',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Unit Profit, Margin & Markup',
              explanation: 'Unit contribution = ${NumberFormatter.format(profitPerUnit, decimals: 2)}.',
              latex: '\\text{Margin} = ${NumberFormatter.format(marginPct, decimals: 2)}\\%, \\quad \\text{Markup} = ${NumberFormatter.format(markupPct, decimals: 2)}\\%',
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'Break-Even Volume',
              explanation: 'Fixed Costs / Unit Contribution.',
              latex: 'BE = \\left\\lceil \\frac{${NumberFormatter.format(input.fixedCosts)}}{${NumberFormatter.format(profitPerUnit)}} \\right\\rceil = $beUnits\\text{ units}',
              isFinal: true,
            ),
          ],
        );

      case FinanceMode.dateDuration:
        final s = input.startDate ?? DateTime(2026, 1, 1);
        final e = input.endDate ?? DateTime(2026, 11, 20);
        final diff = e.difference(s).inDays.abs();
        final weeks = (diff / 7.0).toStringAsFixed(2);
        int businessDays = 0;
        final first = s.isBefore(e) ? s : e;
        final last = s.isBefore(e) ? e : s;
        for (DateTime d = first; d.isBefore(last); d = d.add(const Duration(days: 1))) {
          if (d.weekday != DateTime.saturday && d.weekday != DateTime.sunday) {
            businessDays++;
          }
        }
        return CalculationResult(
          value: '$diff days ($businessDays business days)',
          formattedValue: '$diff days ($weeks weeks, $businessDays weekdays)',
          latexResult: '$diff\\text{ days } ($businessDays\\text{ business days})',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Calendar & Business Day Duration',
              explanation: 'Count elapsed calendar days and Mon–Fri workdays.',
              latex: '\\Delta t = $diff\\text{ days} = $weeks\\text{ weeks} \\quad ($businessDays\\text{ weekdays})',
              isFinal: true,
            ),
          ],
        );
    }
  }
}