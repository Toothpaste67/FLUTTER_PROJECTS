import 'dart:math' as math;
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum ChemTopic {
  stoichiometryYield,
  molarityDilution,
  weakAcidPh,
  hendersonHasselbalch,
  gibbsFreeEnergy,
  nuclearHalfLife,
}

class ChemistrySuiteInput {
  final ChemTopic topic;
  final double a;
  final double b;
  final double c;

  const ChemistrySuiteInput({
    required this.topic,
    this.a = 0.10,
    this.b = 1.8e-5,
    this.c = 0.50,
  });
}

class ChemistrySuiteSolver extends BaseSolver<ChemistrySuiteInput, double> {
  const ChemistrySuiteSolver();

  @override
  String get name => 'Stoichiometry, Solutions, Equilibrium & Nuclear Solver';

  @override
  String get baseFormulaLatex => r'M_1V_1 = M_2V_2, \quad \text{pH} = -\log[H^+], \quad \Delta G = \Delta H - T\Delta S';

  @override
  void validate(ChemistrySuiteInput input) {
    if (input.topic == ChemTopic.weakAcidPh && (input.a <= 0 || input.b <= 0)) {
      throw const SolverException('Concentration C and Ka must be > 0.');
    }
    if (input.topic == ChemTopic.nuclearHalfLife && input.c <= 0) {
      throw const SolverException('Half-life t₁/₂ must be > 0.');
    }
  }

  @override
  CalculationResult<double> compute(ChemistrySuiteInput input) {
    switch (input.topic) {
      case ChemTopic.stoichiometryYield:
        // a = actual yield (g), b = theoretical yield (g) -> % yield
        if (input.b <= 0) throw const SolverException('Theoretical yield must be > 0.');
        final pct = (input.a / input.b) * 100.0;
        final ans = NumberFormatter.format(pct, decimals: 2);
        return CalculationResult<double>(
          value: pct,
          formattedValue: '$ans%',
          latexResult: '\\%\\text{Yield} = $ans\\%',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Percent Yield Formula',
              explanation: 'Divide actual yield by theoretical yield and multiply by 100%.',
              latex: '\\%\\text{Yield} = \\frac{${input.a}\\text{ g}}{${input.b}\\text{ g}} \\times 100\\% = $ans\\%',
              isFinal: true,
            ),
          ],
        );

      case ChemTopic.molarityDilution:
        // a = M1 (M), b = V1 (L), c = V2 (L) -> M2 (M)
        if (input.c <= 0) throw const SolverException('Final volume V₂ must be > 0.');
        final m2 = (input.a * input.b) / input.c;
        final ans = NumberFormatter.format(m2);
        return CalculationResult<double>(
          value: m2,
          formattedValue: '$ans M',
          latexResult: 'M_2 = $ans\\text{ M}',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Dilution Equation (M₁V₁ = M₂V₂)',
              explanation: 'Solve for final molarity M₂.',
              latex: 'M_2 = \\frac{(${input.a}\\text{ M})(${input.b}\\text{ L})}{${input.c}\\text{ L}} = $ans\\text{ M}',
              isFinal: true,
            ),
          ],
        );

      case ChemTopic.weakAcidPh:
        // a = initial acid conc C (M), b = Ka -> ICE table quadratic x^2 + Ka*x - Ka*C = 0
        final conc = input.a;
        final ka = input.b;
        final hPlus = (-ka + math.sqrt(ka * ka + 4 * ka * conc)) / 2.0;
        final ph = -math.log(hPlus) / math.ln10;
        final ans = NumberFormatter.format(ph, decimals: 3);
        return CalculationResult<double>(
          value: ph,
          formattedValue: 'pH = $ans',
          latexResult: '\\text{pH} = $ans',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'ICE Table Equilibrium Quadratic',
              explanation: 'Solve x² + Ka·x - Ka·C = 0 for [H⁺] = x.',
              latex: '[H^+] = \\frac{-K_a + \\sqrt{K_a^2 + 4K_a C}}{2} = ${NumberFormatter.format(hPlus)}\\text{ M}',
            ),
            CalculationStep(
              stepNumber: 2,
              title: 'Compute pH',
              explanation: 'pH = -log₁₀[H⁺].',
              latex: '\\text{pH} = -\\log_{10}(${NumberFormatter.format(hPlus)}) = $ans',
              isFinal: true,
            ),
          ],
        );

      case ChemTopic.hendersonHasselbalch:
        // a = pKa, b = [A-], c = [HA]
        if (input.b <= 0 || input.c <= 0) {
          throw const SolverException('[A⁻] and [HA] must be > 0.');
        }
        final ph = input.a + math.log(input.b / input.c) / math.ln10;
        final ans = NumberFormatter.format(ph, decimals: 3);
        return CalculationResult<double>(
          value: ph,
          formattedValue: 'pH = $ans',
          latexResult: '\\text{pH} = $ans',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Henderson-Hasselbalch Buffer Equation',
              explanation: 'pH = pKa + log₁₀([A⁻]/[HA]).',
              latex: '\\text{pH} = ${input.a} + \\log_{10}\\left(\\frac{${input.b}}{${input.c}}\\right) = $ans',
              isFinal: true,
            ),
          ],
        );

      case ChemTopic.gibbsFreeEnergy:
        // a = ΔH (kJ/mol), b = T (K), c = ΔS (J/mol·K)
        final dg = input.a - input.b * (input.c / 1000.0);
        final ans = NumberFormatter.format(dg);
        final spont = dg < 0 ? 'Spontaneous (ΔG < 0)' : 'Non-spontaneous (ΔG > 0)';
        return CalculationResult<double>(
          value: dg,
          formattedValue: '$ans kJ/mol ($spont)',
          latexResult: '\\Delta G = $ans\\text{ kJ/mol}',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Gibbs Free Energy Equation',
              explanation: 'Convert ΔS to kJ/(mol·K) and evaluate ΔG = ΔH - TΔS.',
              latex: '\\Delta G = ${input.a} - (${input.b})(${NumberFormatter.format(input.c / 1000.0)}) = $ans\\text{ kJ/mol}',
              isFinal: true,
            ),
          ],
        );

      case ChemTopic.nuclearHalfLife:
        // a = N0, b = elapsed time t, c = half-life t1/2
        final rem = input.a * math.pow(0.5, input.b / input.c);
        final ans = NumberFormatter.format(rem);
        return CalculationResult<double>(
          value: rem,
          formattedValue: 'N(t) = $ans',
          latexResult: 'N(t) = $ans',
          steps: [
            CalculationStep(
              stepNumber: 1,
              title: 'Exponential Radioactive Decay',
              explanation: 'N(t) = N₀ · (1/2)^(t / t₁/₂).',
              latex: 'N(t) = ${input.a} \\left(\\frac{1}{2}\\right)^{${input.b}/${input.c}} = $ans',
              isFinal: true,
            ),
          ],
        );
    }
  }
}