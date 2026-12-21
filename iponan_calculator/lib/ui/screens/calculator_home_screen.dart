import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/calculator_provider.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/solver_exception.dart';
import '../../core/units/physical_constants.dart';
import '../../engines/01_arithmetic/base_n_solver.dart';
import '../../engines/01_arithmetic/complex_solver.dart';
import '../../engines/01_arithmetic/expression_solver.dart';
import '../../engines/01_arithmetic/number_theory_solver.dart';
import '../../engines/02_algebra/linear_matrix_series_solver.dart';
import '../../engines/02_algebra/polynomial_solver.dart';
import '../../engines/03_geometry/geometry_trig_solver.dart';
import '../../engines/04_calculus/calculus_solver.dart';
import '../../engines/05_statistics/statistics_solver.dart';
import '../../engines/06_finance/finance_solver.dart';
import '../../engines/07_physics/physics_solver.dart';
import '../../engines/08_chemistry/chemistry_suite_solver.dart';
import '../../engines/08_chemistry/gas_laws_solver.dart';
import '../../engines/08_chemistry/molar_mass_solver.dart';
import '../../engines/08_chemistry/periodic_table_data.dart';
import '../../engines/09_converters/unit_converter_solver.dart';
import '../../main.dart';
import '../layout/adaptive_calculator_shell.dart';
import '../widgets/scientific_keypad.dart';

class _DomainInfo {
  final String shortName;
  final String fullTitle;
  final IconData icon;
  const _DomainInfo(this.shortName, this.fullTitle, this.icon);
}

class _FieldSpec {
  final TextEditingController controller;
  final String label;
  final bool isNumeric;
  const _FieldSpec(this.controller, this.label, this.isNumeric);
}

class CalculatorHomeScreen extends ConsumerStatefulWidget {
  const CalculatorHomeScreen({super.key});

  @override
  ConsumerState<CalculatorHomeScreen> createState() =>
      _CalculatorHomeScreenState();
}

class _CalculatorHomeScreenState extends ConsumerState<CalculatorHomeScreen> {
  int _domainIndex = 0;
  int _subToolIndex = 0;

  final _c1 = TextEditingController();
  final _c2 = TextEditingController();
  final _c3 = TextEditingController();
  final _c4 = TextEditingController();

  bool _isDegrees = true;
  UnitCategory _unitCat = UnitCategory.length;
  String _fromUnit = 'km';
  String _toUnit = 'mi';
  PhysicsTopic _physTopic = PhysicsTopic.suvatKinematics;
  ChemTopic _chemTopic = ChemTopic.weakAcidPh;
  GasVariable _gasTarget = GasVariable.pressure;

  CalculationResult<dynamic>? _result;
  String? _error;

  static const List<_DomainInfo> _domains = [
    _DomainInfo('Arithmetic', '01. Arithmetic & Number Systems', Icons.calculate),
    _DomainInfo('Algebra', '02. Algebra & Discrete Math', Icons.functions),
    _DomainInfo('Geometry', '03. Geometry & Trigonometry', Icons.change_history),
    _DomainInfo('Calculus', '04. Numerical Calculus', Icons.show_chart),
    _DomainInfo('Statistics', '05. Probability & Statistics', Icons.bar_chart),
    _DomainInfo('Finance', '06. Finance & Everyday', Icons.attach_money),
    _DomainInfo('Physics', '07. Physics', Icons.bolt),
    _DomainInfo('Chemistry', '08. Chemistry', Icons.science),
    _DomainInfo('Converters', '09. Unit Converters & Constants', Icons.swap_horiz),
  ];

  static const List<List<String>> _subTools = [
    [
      'Basic & Scientific Calculator',
      'GCF & LCM',
      'Base-N & Bitwise',
      'Complex Numbers',
    ],
    [
      'Quadratic Roots',
      'Linear System (2x2)',
      'Matrix Det/Inv',
      'Vectors',
      'Series (Sigma)',
    ],
    [
      'Triangle (SSS)',
      'Triangle (SAS)',
      '2D Shapes',
      '3D Solids',
      'Coordinate Geo',
    ],
    [
      'Derivative f\'(a)',
      'Definite Integral',
      'Numerical Limit',
      'Taylor Series',
    ],
    [
      'Descriptive Stats',
      'nPr / nCr',
      'Normal Dist',
      'Binomial Dist',
      'Linear Regression',
    ],
    [
      'Compound Interest',
      'Loan PMT',
      'Margin & Break-Even',
      'Date Duration',
    ],
    ['Physics Formulas'],
    ['Molar Mass', 'Ideal Gas Law', 'Solutions / pH / Nuclear'],
    ['Unit Converter', 'Constants & Periodic Table'],
  ];

  @override
  void dispose() {
    _c1.dispose();
    _c2.dispose();
    _c3.dispose();
    _c4.dispose();
    super.dispose();
  }

  void _clearFields() {
    _c1.clear();
    _c2.clear();
    _c3.clear();
    _c4.clear();
    _result = null;
    _error = null;
  }

  void _selectDomain(int d, [int sub = 0]) {
    setState(() {
      _domainIndex = d;
      _subToolIndex = sub;
      _clearFields();
    });
  }

  void _solve() {
    setState(() {
      _error = null;
      try {
        final res = _computeCurrent();
        _result = res;
        final inputs = [_c1.text, _c2.text, _c3.text, _c4.text]
            .where((t) => t.trim().isNotEmpty)
            .join(', ');
        ref.read(calculatorProvider.notifier).setResult(
              res,
              domain: _domains[_domainIndex].shortName,
              subTool: _subTools[_domainIndex][_subToolIndex],
              inputSummary: inputs.isEmpty ? 'No inputs' : inputs,
            );
      } on SolverException catch (e) {
        _result = null;
        _error = e.message;
      } catch (e) {
        _result = null;
        _error = e.toString();
      }
    });
  }

  void _showHistorySheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final history = ref.watch(calculatorProvider).history;
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: const Text(
                      'Calculation History',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    trailing: history.isEmpty
                        ? null
                        : TextButton(
                            onPressed: () {
                              ref
                                  .read(calculatorProvider.notifier)
                                  .clearHistory();
                            },
                            child: const Text('Clear'),
                          ),
                  ),
                  const Divider(height: 1),
                  if (history.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No calculations yet.'),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: history.length,
                        itemBuilder: (_, i) {
                          final item = history[i];
                          return ListTile(
                            title: Text('${item.domain} • ${item.subTool}'),
                            subtitle: Text(
                              item.inputSummary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              setState(() {
                                _result = item.result;
                                _error = null;
                              });
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<double> _parseList(String s, String label) {
    final trimmed = s.trim();
    if (trimmed.isEmpty) {
      throw SolverException('Please enter $label.');
    }
    return trimmed
        .split(',')
        .map(
          (e) =>
              double.tryParse(e.trim()) ??
              (throw SolverException('Invalid number list in $label: "$s"')),
        )
        .toList();
  }

  double _reqDouble(TextEditingController c, String label) {
    final trimmed = c.text.trim();
    if (trimmed.isEmpty) {
      throw SolverException('Please enter $label.');
    }
    final val = double.tryParse(trimmed);
    if (val == null) {
      throw SolverException('Invalid number for $label.');
    }
    return val;
  }

  int _reqInt(TextEditingController c, String label) {
    final trimmed = c.text.trim();
    if (trimmed.isEmpty) {
      throw SolverException('Please enter $label.');
    }
    final val = int.tryParse(trimmed);
    if (val == null) {
      throw SolverException('Invalid integer for $label.');
    }
    return val;
  }

  String _reqText(TextEditingController c, String label) {
    final trimmed = c.text.trim();
    if (trimmed.isEmpty) {
      throw SolverException('Please enter $label.');
    }
    return trimmed;
  }

  CalculationResult<dynamic> _computeCurrent() {
    switch (_domainIndex) {
      case 0:
        if (_subToolIndex == 0) {
          return const ExpressionSolver().solve(
            ExpressionInput(
              expression: _reqText(_c1, 'an expression'),
              isDegrees: _isDegrees,
            ),
          );
        } else if (_subToolIndex == 1) {
          return const NumberTheorySolver().solve(
            NumberTheoryInput(
              mode: NumberTheoryMode.gcfLcm,
              a: _reqInt(_c1, 'Integer A'),
              b: _reqInt(_c2, 'Integer B'),
            ),
          );
        } else if (_subToolIndex == 2) {
          return const BaseNSolver().solve(
            BaseNInput(
              operandA: _reqText(_c1, 'Integer A'),
              operandB: _reqText(_c2, 'Integer B'),
              op: BitwiseOp.and,
            ),
          );
        } else {
          return const ComplexSolver().solve(
            ComplexInput(
              op: ComplexOp.multiply,
              real1: _reqDouble(_c1, 'z1 Real (a1)'),
              imag1: _reqDouble(_c2, 'z1 Imag (b1)'),
              real2: _reqDouble(_c3, 'z2 Real (a2)'),
              imag2: _reqDouble(_c4, 'z2 Imag (b2)'),
              angleInDegrees: _isDegrees,
            ),
          );
        }

      case 1:
        if (_subToolIndex == 0) {
          return const PolynomialSolver().solve(
            PolynomialInput(
              mode: PolyMode.quadratic,
              a: _reqDouble(_c1, 'Coeff a (x^2)'),
              b: _reqDouble(_c2, 'Coeff b (x)'),
              c: _reqDouble(_c3, 'Constant c'),
            ),
          );
        } else if (_subToolIndex == 1) {
          return const AlgebraSuiteSolver().solve(
            AlgebraSuiteInput(
              tool: AlgebraTool.linearSystem,
              matrixA: [
                _parseList(_c1.text, 'Row 1'),
                _parseList(_c2.text, 'Row 2'),
              ],
              vectorB: _parseList(_c3.text, 'Constants b'),
            ),
          );
        } else if (_subToolIndex == 2) {
          return const AlgebraSuiteSolver().solve(
            AlgebraSuiteInput(
              tool: AlgebraTool.matrixOps,
              matrixA: [
                _parseList(_c1.text, 'Row 1'),
                _parseList(_c2.text, 'Row 2'),
              ],
            ),
          );
        } else if (_subToolIndex == 3) {
          return const AlgebraSuiteSolver().solve(
            AlgebraSuiteInput(
              tool: AlgebraTool.vectorOps,
              vectorU: _parseList(_c1.text, 'Vector u'),
              vectorV: _parseList(_c2.text, 'Vector v'),
            ),
          );
        } else {
          return const AlgebraSuiteSolver().solve(
            AlgebraSuiteInput(
              tool: AlgebraTool.sigmaSeries,
              seriesExpr: _reqText(_c1, 'Term Formula f(k)'),
              startK: _reqInt(_c2, 'Start k'),
              endK: _reqInt(_c3, 'End k'),
            ),
          );
        }

      case 2:
        final modes = [
          GeometryMode.triangleSSS,
          GeometryMode.triangleSAS,
          GeometryMode.shape2D,
          GeometryMode.solid3D,
          GeometryMode.coordinate2Points,
        ];
        if (_subToolIndex == 0) {
          return const GeometryTrigSolver().solve(
            GeometryInput(
              mode: modes[0],
              a: _reqDouble(_c1, 'Side a'),
              b: _reqDouble(_c2, 'Side b'),
              c: _reqDouble(_c3, 'Side c'),
            ),
          );
        } else if (_subToolIndex == 1) {
          return const GeometryTrigSolver().solve(
            GeometryInput(
              mode: modes[1],
              a: _reqDouble(_c1, 'Side a'),
              b: _reqDouble(_c2, 'Side b'),
              angleDeg: _reqDouble(_c4, 'Angle C (deg)'),
            ),
          );
        } else if (_subToolIndex == 2) {
          return const GeometryTrigSolver().solve(
            GeometryInput(
              mode: modes[2],
              a: _reqDouble(_c1, 'Radius / Base a'),
              b: _reqDouble(_c2, 'Width / Base b'),
            ),
          );
        } else if (_subToolIndex == 3) {
          return const GeometryTrigSolver().solve(
            GeometryInput(
              mode: modes[3],
              a: _reqDouble(_c1, 'Radius / Length'),
              b: _reqDouble(_c2, 'Height h'),
            ),
          );
        } else {
          return const GeometryTrigSolver().solve(
            GeometryInput(
              mode: modes[4],
              x1: _reqDouble(_c1, 'x1'),
              y1: _reqDouble(_c2, 'y1'),
              x2: _reqDouble(_c3, 'x2'),
              y2: _reqDouble(_c4, 'y2'),
            ),
          );
        }

      case 3:
        final modes = [
          CalculusMode.derivative,
          CalculusMode.definiteIntegral,
          CalculusMode.numericalLimit,
          CalculusMode.taylorSeries,
        ];
        final expr = _reqText(_c1, 'Function f(x)');
        final a = _reqDouble(_c2, _subToolIndex == 1 ? 'Lower Limit a' : 'Point a');
        final b = _subToolIndex == 1 ? _reqDouble(_c3, 'Upper Limit b') : 2.0;
        final evalX = _subToolIndex == 3 ? _reqDouble(_c4, 'Evaluate at x') : 0.5;
        return const CalculusSolver().solve(
          CalculusInput(
            mode: modes[_subToolIndex],
            expr: expr,
            pointA: a,
            upperB: b,
            evalAtX: evalX,
          ),
        );

      case 4:
        final modes = [
          StatsMode.descriptive,
          StatsMode.combinatorics,
          StatsMode.normalDist,
          StatsMode.binomialDist,
          StatsMode.linearRegression,
        ];
        return const StatisticsSolver().solve(
          StatisticsInput(
            mode: modes[_subToolIndex],
            dataX: _subToolIndex == 0 || _subToolIndex == 4
                ? _parseList(_c1.text, 'Dataset / X Values')
                : const [1, 2],
            dataY: _subToolIndex == 4
                ? _parseList(_c2.text, 'Y Values')
                : const [1, 2],
            n: (_subToolIndex == 1 || _subToolIndex == 3)
                ? _reqInt(_c3, 'Total Items / Trials (n)')
                : 10,
            r: (_subToolIndex == 1 || _subToolIndex == 3)
                ? _reqInt(_c4, 'Chosen / Successes (r)')
                : 3,
            xValue: _subToolIndex == 2
                ? _reqDouble(_c3, 'X Value (z-score)')
                : 1.96,
          ),
        );

      case 5:
        final modes = [
          FinanceMode.compoundInterest,
          FinanceMode.loanPayment,
          FinanceMode.marginBreakEven,
          FinanceMode.dateDuration,
        ];
        if (_subToolIndex == 2) {
          return const FinanceSolver().solve(
            FinanceInput(
              mode: modes[2],
              sellingPrice: _reqDouble(_c1, 'Selling Price'),
              unitCost: _reqDouble(_c2, 'Unit Cost'),
              fixedCosts: _reqDouble(_c3, 'Fixed Costs'),
            ),
          );
        } else if (_subToolIndex == 3) {
          return const FinanceSolver().solve(
            FinanceInput(mode: modes[3]),
          );
        }
        return const FinanceSolver().solve(
          FinanceInput(
            mode: modes[_subToolIndex],
            principal: _reqDouble(_c1, 'Principal'),
            annualRatePct: _reqDouble(_c2, 'Annual Rate (%)'),
            years: _reqDouble(_c3, 'Term (Years)'),
          ),
        );

      case 6:
        final a = _reqDouble(_c1, _fieldSpecs()[0].label);
        final b = _physTopic == PhysicsTopic.photonEnergy
            ? 0.0
            : _reqDouble(_c2, _fieldSpecs()[1].label);
        final c = (_physTopic == PhysicsTopic.suvatKinematics ||
                _physTopic == PhysicsTopic.snellsLaw ||
                _physTopic == PhysicsTopic.heatTransfer ||
                _physTopic == PhysicsTopic.coulombsLaw)
            ? _reqDouble(_c3, _fieldSpecs()[2].label)
            : 0.0;
        return const PhysicsSolver().solve(
          PhysicsInput(topic: _physTopic, a: a, b: b, c: c),
        );

      case 7:
        if (_subToolIndex == 0) {
          return const MolarMassSolver().solve(
            MolarMassInput(_reqText(_c1, 'Chemical Formula')),
          );
        } else if (_subToolIndex == 1) {
          return const IdealGasLawSolver().solve(
            IdealGasInput(
              target: _gasTarget,
              pressure: _gasTarget != GasVariable.pressure
                  ? _reqDouble(_c1, 'Pressure P (atm)')
                  : 1,
              volume: _gasTarget != GasVariable.volume
                  ? _reqDouble(_c2, 'Volume V (L)')
                  : 1,
              moles: _gasTarget != GasVariable.moles
                  ? _reqDouble(_c3, 'Amount n (mol)')
                  : 1,
              temperature: _gasTarget != GasVariable.temperature
                  ? _reqDouble(_c4, 'Temp T (C)')
                  : 25,
              temperatureUnit: TemperatureUnit.celsius,
            ),
          );
        } else {
          final specs = _fieldSpecs();
          return const ChemistrySuiteSolver().solve(
            ChemistrySuiteInput(
              topic: _chemTopic,
              a: _reqDouble(_c1, specs[0].label),
              b: _reqDouble(_c2, specs[1].label),
              c: specs.length > 2 ? _reqDouble(_c3, specs[2].label) : 0,
            ),
          );
        }

      default:
        return const UnitConverterSolver().solve(
          UnitConvertInput(
            category: _unitCat,
            value: _reqDouble(_c1, 'Value to Convert'),
            fromUnit: _fromUnit,
            toUnit: _toUnit,
          ),
        );
    }
  }

  String _titleCase(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1).toLowerCase()}';

  String _gasVariableLabel(GasVariable v) => switch (v) {
        GasVariable.pressure => 'Pressure (P)',
        GasVariable.volume => 'Volume (V)',
        GasVariable.moles => 'Amount in Moles (n)',
        GasVariable.temperature => 'Temperature (T)',
      };

  String _chemTopicLabel(ChemTopic t) => switch (t) {
        ChemTopic.stoichiometryYield => 'Stoichiometry & Percent Yield',
        ChemTopic.molarityDilution => 'Molarity & Dilution (M₁V₁ = M₂V₂)',
        ChemTopic.weakAcidPh => 'Weak Acid Equilibrium (pH)',
        ChemTopic.hendersonHasselbalch => 'Henderson-Hasselbalch Buffer (pH)',
        ChemTopic.gibbsFreeEnergy => 'Gibbs Free Energy (ΔG = ΔH - TΔS)',
        ChemTopic.nuclearHalfLife => 'Nuclear Radioactive Half-Life',
      };

  List<_FieldSpec> _fieldSpecs() {
    switch (_domainIndex) {
      case 0:
        if (_subToolIndex == 1 || _subToolIndex == 2) {
          return [
            _FieldSpec(_c1, 'Integer A', true),
            _FieldSpec(_c2, 'Integer B', true),
          ];
        }
        return [
          _FieldSpec(_c1, 'z1 Real (a1)', true),
          _FieldSpec(_c2, 'z1 Imag (b1)', true),
          _FieldSpec(_c3, 'z2 Real (a2)', true),
          _FieldSpec(_c4, 'z2 Imag (b2)', true),
        ];
      case 1:
        if (_subToolIndex == 0) {
          return [
            _FieldSpec(_c1, 'Coeff a (x^2)', true),
            _FieldSpec(_c2, 'Coeff b (x)', true),
            _FieldSpec(_c3, 'Constant c', true),
          ];
        }
        if (_subToolIndex == 1) {
          return [
            _FieldSpec(_c1, 'Row 1 (e.g. 2, 1)', false),
            _FieldSpec(_c2, 'Row 2 (e.g. 5, 3)', false),
            _FieldSpec(_c3, 'Constants b (e.g. 8, 21)', false),
          ];
        }
        if (_subToolIndex == 2) {
          return [
            _FieldSpec(_c1, 'Row 1 (e.g. 4, 7)', false),
            _FieldSpec(_c2, 'Row 2 (e.g. 2, 6)', false),
          ];
        }
        if (_subToolIndex == 3) {
          return [
            _FieldSpec(_c1, 'Vector u (e.g. 3, 4, 0)', false),
            _FieldSpec(_c2, 'Vector v (e.g. -4, 3, 5)', false),
          ];
        }
        return [
          _FieldSpec(_c1, 'Term Formula f(k)', false),
          _FieldSpec(_c2, 'Start k', true),
          _FieldSpec(_c3, 'End k', true),
        ];
      case 2:
        if (_subToolIndex == 0) {
          return [
            _FieldSpec(_c1, 'Side a', true),
            _FieldSpec(_c2, 'Side b', true),
            _FieldSpec(_c3, 'Side c', true),
          ];
        }
        if (_subToolIndex == 1) {
          return [
            _FieldSpec(_c1, 'Side a', true),
            _FieldSpec(_c2, 'Side b', true),
            _FieldSpec(_c4, 'Angle C (deg)', true),
          ];
        }
        if (_subToolIndex == 2) {
          return [
            _FieldSpec(_c1, 'Radius / Base a', true),
            _FieldSpec(_c2, 'Width / Base b', true),
          ];
        }
        if (_subToolIndex == 3) {
          return [
            _FieldSpec(_c1, 'Radius / Length', true),
            _FieldSpec(_c2, 'Height h', true),
          ];
        }
        return [
          _FieldSpec(_c1, 'x1', true),
          _FieldSpec(_c2, 'y1', true),
          _FieldSpec(_c3, 'x2', true),
          _FieldSpec(_c4, 'y2', true),
        ];
      case 3:
        if (_subToolIndex == 1) {
          return [
            _FieldSpec(_c1, 'Integrand f(x)', false),
            _FieldSpec(_c2, 'Lower Limit a', true),
            _FieldSpec(_c3, 'Upper Limit b', true),
          ];
        }
        if (_subToolIndex == 3) {
          return [
            _FieldSpec(_c1, 'Function f(x)', false),
            _FieldSpec(_c2, 'Center a', true),
            _FieldSpec(_c4, 'Evaluate at x', true),
          ];
        }
        return [
          _FieldSpec(_c1, 'Function f(x)', false),
          _FieldSpec(_c2, 'Point a', true),
        ];
      case 4:
        if (_subToolIndex == 0) {
          return [_FieldSpec(_c1, 'Dataset (comma-separated)', false)];
        }
        if (_subToolIndex == 1) {
          return [
            _FieldSpec(_c3, 'Total Items (n)', true),
            _FieldSpec(_c4, 'Chosen Items (r)', true),
          ];
        }
        if (_subToolIndex == 2) {
          return [_FieldSpec(_c3, 'X Value (z-score)', true)];
        }
        if (_subToolIndex == 3) {
          return [
            _FieldSpec(_c3, 'Trials (n)', true),
            _FieldSpec(_c4, 'Successes (k)', true),
          ];
        }
        return [
          _FieldSpec(_c1, 'X Values (comma-separated)', false),
          _FieldSpec(_c2, 'Y Values (comma-separated)', false),
        ];
      case 5:
        if (_subToolIndex == 2) {
          return [
            _FieldSpec(_c1, 'Selling Price (\$)', true),
            _FieldSpec(_c2, 'Unit Cost (\$)', true),
            _FieldSpec(_c3, 'Fixed Costs (\$)', true),
          ];
        }
        if (_subToolIndex == 3) return [];
        return [
          _FieldSpec(_c1, 'Principal (\$)', true),
          _FieldSpec(_c2, 'Annual Rate (%)', true),
          _FieldSpec(_c3, 'Term (Years)', true),
        ];
      case 6:
        return switch (_physTopic) {
          PhysicsTopic.suvatKinematics => [
              _FieldSpec(_c1, 'Initial Velocity u (m/s)', true),
              _FieldSpec(_c2, 'Acceleration a (m/s^2)', true),
              _FieldSpec(_c3, 'Time t (s)', true),
            ],
          PhysicsTopic.projectileMotion => [
              _FieldSpec(_c1, 'Launch Speed v0 (m/s)', true),
              _FieldSpec(_c2, 'Launch Angle (deg)', true),
            ],
          PhysicsTopic.kineticEnergyWork => [
              _FieldSpec(_c1, 'Mass m (kg)', true),
              _FieldSpec(_c2, 'Velocity v (m/s)', true),
            ],
          PhysicsTopic.snellsLaw => [
              _FieldSpec(_c1, 'Index n1', true),
              _FieldSpec(_c2, 'Index n2', true),
              _FieldSpec(_c3, 'Incident Angle (deg)', true),
            ],
          PhysicsTopic.heatTransfer => [
              _FieldSpec(_c1, 'Mass m (kg)', true),
              _FieldSpec(_c2, 'Specific Heat c', true),
              _FieldSpec(_c3, 'Temp Change dT (K)', true),
            ],
          PhysicsTopic.ohmsLaw => [
              _FieldSpec(_c1, 'Voltage V (V)', true),
              _FieldSpec(_c2, 'Resistance R (ohm)', true),
            ],
          PhysicsTopic.coulombsLaw => [
              _FieldSpec(_c1, 'Charge q1 (C)', true),
              _FieldSpec(_c2, 'Charge q2 (C)', true),
              _FieldSpec(_c3, 'Distance r (m)', true),
            ],
          PhysicsTopic.escapeVelocity => [
              _FieldSpec(_c1, 'Planet Mass M (kg)', true),
              _FieldSpec(_c2, 'Radius r (m)', true),
            ],
          PhysicsTopic.photonEnergy => [
              _FieldSpec(_c1, 'Frequency f (Hz)', true),
            ],
        };
      case 7:
        if (_subToolIndex == 0) {
          return [_FieldSpec(_c1, 'Chemical Formula (e.g. Ca(OH)2)', false)];
        }
        if (_subToolIndex == 1) {
          return [
            if (_gasTarget != GasVariable.pressure)
              _FieldSpec(_c1, 'Pressure P (atm)', true),
            if (_gasTarget != GasVariable.volume)
              _FieldSpec(_c2, 'Volume V (L)', true),
            if (_gasTarget != GasVariable.moles)
              _FieldSpec(_c3, 'Amount n (mol)', true),
            if (_gasTarget != GasVariable.temperature)
              _FieldSpec(_c4, 'Temp T (C)', true),
          ];
        }
        return switch (_chemTopic) {
          ChemTopic.stoichiometryYield => [
              _FieldSpec(_c1, 'Actual Yield (g)', true),
              _FieldSpec(_c2, 'Theoretical Yield (g)', true),
            ],
          ChemTopic.molarityDilution => [
              _FieldSpec(_c1, 'Initial Molarity M1', true),
              _FieldSpec(_c2, 'Initial Volume V1 (L)', true),
              _FieldSpec(_c3, 'Final Volume V2 (L)', true),
            ],
          ChemTopic.weakAcidPh => [
              _FieldSpec(_c1, 'Acid Conc C (M)', true),
              _FieldSpec(_c2, 'Constant Ka', true),
            ],
          ChemTopic.hendersonHasselbalch => [
              _FieldSpec(_c1, 'pKa', true),
              _FieldSpec(_c2, 'Base [A-] (M)', true),
              _FieldSpec(_c3, 'Acid [HA] (M)', true),
            ],
          ChemTopic.gibbsFreeEnergy => [
              _FieldSpec(_c1, 'Enthalpy dH (kJ/mol)', true),
              _FieldSpec(_c2, 'Temp T (K)', true),
              _FieldSpec(_c3, 'Entropy dS (J/mol*K)', true),
            ],
          ChemTopic.nuclearHalfLife => [
              _FieldSpec(_c1, 'Initial N0', true),
              _FieldSpec(_c2, 'Elapsed Time t', true),
              _FieldSpec(_c3, 'Half-Life t1/2', true),
            ],
        };
      default:
        return [_FieldSpec(_c1, 'Value to Convert', true)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentDomain = _domains[_domainIndex];
    final currentTools = _subTools[_domainIndex];
    final themeMode = ref.watch(themeModeProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _solve,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            setState(_clearFields),
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Iponan Calculator'),
        actions: [
          IconButton(
            tooltip: 'Calculation History',
            icon: const Icon(Icons.history),
            onPressed: _showHistorySheet,
          ),
          IconButton(
            tooltip: themeMode == ThemeMode.dark
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Iponan Calculator',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select Category & Calculator Mode',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              for (int i = 0; i < _domains.length; i++)
                ListTile(
                  leading: Icon(_domains[i].icon),
                  title: Text(_domains[i].fullTitle),
                  selected: _domainIndex == i,
                  onTap: () {
                    Navigator.pop(context);
                    _selectDomain(i);
                  },
                ),
            ],
          ),
        ),
      ),
      body: AdaptiveCalculatorShell(
        moduleTitle: currentDomain.fullTitle,
        formulaLatex: _result?.steps.first.latex ?? '',
        result: _result,
        errorMessage: _error,
        inputArea: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('domain_$_domainIndex'),
                    initialValue: _domainIndex,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      for (int i = 0; i < _domains.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Row(
                            children: [
                              Icon(_domains[i].icon, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _domains[i].shortName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) _selectDomain(v);
                    },
                  ),
                ),
                if (currentTools.length > 1) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('sub_${_domainIndex}_$_subToolIndex'),
                      initialValue: _subToolIndex,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Feature',
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        for (int s = 0; s < currentTools.length; s++)
                          DropdownMenuItem(
                            value: s,
                            child: Text(
                              currentTools[s],
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) _selectDomain(_domainIndex, v);
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            _buildActiveInputs(),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildActiveInputs() {
    if (_domainIndex == 0 && _subToolIndex == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _c1,
            style: const TextStyle(fontSize: 18, fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Expression',
              hintText: 'Enter expression or use keypad',
            ),
            onSubmitted: (_) => _solve(),
          ),
          const SizedBox(height: 10),
          ScientificKeypad(
            controller: _c1,
            isDegrees: _isDegrees,
            onToggleDegrees: (deg) {
              setState(() => _isDegrees = deg);
              if (_c1.text.trim().isNotEmpty) _solve();
            },
            onEvaluate: _solve,
          ),
        ],
      );
    }

    if (_domainIndex == 8 && _subToolIndex == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CODATA Physical Constants',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...PhysicalConstants.all.map(
            (c) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('${c.name} (${c.symbol})'),
              trailing: Text('${c.value} ${c.unit}'),
            ),
          ),
          const Divider(),
          Text(
            'Periodic Table (118 Elements)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: PeriodicTableData.bySymbol.values
                .map(
                  (e) => Chip(
                    label: Text(
                      '${e.atomicNumber}. ${e.symbol} (${e.atomicMass})',
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      );
    }

    final specs = _fieldSpecs();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_domainIndex == 6) ...[
          DropdownButtonFormField<PhysicsTopic>(
            key: ValueKey('phys_$_physTopic'),
            initialValue: _physTopic,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Physics Formula'),
            items: PhysicsTopic.values
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(t.label, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _physTopic = v;
                  _clearFields();
                });
              }
            },
          ),
          const SizedBox(height: 10),
        ],
        if (_domainIndex == 7 && _subToolIndex == 1) ...[
          DropdownButtonFormField<GasVariable>(
            key: ValueKey('gas_$_gasTarget'),
            initialValue: _gasTarget,
            decoration:
                const InputDecoration(labelText: 'Solve Ideal Gas Law For'),
            items: GasVariable.values
                .map(
                  (v) => DropdownMenuItem(
                    value: v,
                    child: Text(_gasVariableLabel(v)),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _gasTarget = v;
                  _clearFields();
                });
              }
            },
          ),
          const SizedBox(height: 10),
        ],
        if (_domainIndex == 7 && _subToolIndex == 2) ...[
          DropdownButtonFormField<ChemTopic>(
            key: ValueKey('chem_$_chemTopic'),
            initialValue: _chemTopic,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Chemistry Topic'),
            items: ChemTopic.values
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(
                      _chemTopicLabel(t),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _chemTopic = v;
                  _clearFields();
                });
              }
            },
          ),
          const SizedBox(height: 10),
        ],
        if (_domainIndex == 8 && _subToolIndex == 0) ...[
          DropdownButtonFormField<UnitCategory>(
            key: ValueKey('unit_$_unitCat'),
            initialValue: _unitCat,
            decoration:
                const InputDecoration(labelText: 'Measurement Category'),
            items: UnitCategory.values
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text(_titleCase(c.name)),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _unitCat = v;
                  final units = UnitConverterSolver.unitsFor(v);
                  _fromUnit = units.first;
                  _toUnit = units.length > 1 ? units[1] : units.first;
                  _clearFields();
                });
              }
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('from_$_fromUnit'),
                  initialValue: _fromUnit,
                  decoration: const InputDecoration(labelText: 'From'),
                  items: UnitConverterSolver.unitsFor(_unitCat)
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _fromUnit = v;
                        _result = null;
                        _error = null;
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('to_$_toUnit'),
                  initialValue: _toUnit,
                  decoration: const InputDecoration(labelText: 'To'),
                  items: UnitConverterSolver.unitsFor(_unitCat)
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _toUnit = v;
                        _result = null;
                        _error = null;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        for (final field in specs) ...[
          TextField(
            controller: field.controller,
            keyboardType: field.isNumeric
                ? const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  )
                : TextInputType.text,
            decoration: InputDecoration(labelText: field.label),
            onSubmitted: (_) => _solve(),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        Row(
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(100, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => setState(_clearFields),
              icon: const Icon(Icons.backspace_outlined, size: 18),
              label: const Text('Clear'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _solve,
                icon: const Icon(Icons.calculate),
                label: const Text('Calculate'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}