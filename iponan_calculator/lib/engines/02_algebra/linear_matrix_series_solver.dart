import 'dart:math' as math;
import 'package:ml_linalg/linalg.dart';
import '../../core/ast/expr_node.dart';
import '../../core/ast/expr_parser.dart';
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/utils/number_formatter.dart';

enum AlgebraTool { linearSystem, matrixOps, vectorOps, sigmaSeries, piProduct }

class AlgebraSuiteInput {
  final AlgebraTool tool;
  final List<List<double>> matrixA;
  final List<double> vectorB;
  final List<double> vectorU;
  final List<double> vectorV;
  final String seriesExpr;
  final int startK;
  final int endK;

  const AlgebraSuiteInput({
    required this.tool,
    this.matrixA = const [
      [2, 1],
      [5, 3],
    ],
    this.vectorB = const [8, 21],
    this.vectorU = const [3, 4, 0],
    this.vectorV = const [-4, 3, 5],
    this.seriesExpr = 'k^2 + 1',
    this.startK = 1,
    this.endK = 5,
  });
}

class AlgebraSuiteSolver extends BaseSolver<AlgebraSuiteInput, String> {
  const AlgebraSuiteSolver();

  @override
  String get name => 'Linear Systems, Matrices, Vectors & Series';

  @override
  String get baseFormulaLatex => r'A\mathbf{x} = \mathbf{b}, \quad \sum_{k=a}^{b} f(k)';

  @override
  void validate(AlgebraSuiteInput input) {
    if (input.tool == AlgebraTool.sigmaSeries || input.tool == AlgebraTool.piProduct) {
      if (input.endK < input.startK) {
        throw const SolverException('Upper bound must be >= lower bound.');
      }
      if (input.endK - input.startK > 10000) {
        throw const SolverException('Maximum range is 10,000 terms.');
      }
      ExprParser.parse(input.seriesExpr);
    }
  }

  @override
  CalculationResult<String> compute(AlgebraSuiteInput input) {
    return switch (input.tool) {
      AlgebraTool.linearSystem => _solveLinearSystem(input.matrixA, input.vectorB),
      AlgebraTool.matrixOps => _solveMatrix(input.matrixA),
      AlgebraTool.vectorOps => _solveVectors(input.vectorU, input.vectorV),
      AlgebraTool.sigmaSeries => _solveSeries(input.seriesExpr, input.startK, input.endK, isProduct: false),
      AlgebraTool.piProduct => _solveSeries(input.seriesExpr, input.startK, input.endK, isProduct: true),
    };
  }

  CalculationResult<String> _solveLinearSystem(List<List<double>> a, List<double> b) {
    final n = a.length;
    final aug = List.generate(n, (i) => [...a[i], b[i]]);
    final steps = <CalculationStep>[
      CalculationStep(
        stepNumber: 1,
        title: 'Augmented Matrix [A | b]',
        explanation: 'Set up $n×$n linear system for Gaussian elimination.',
        latex: _matrixToLatex(aug),
      ),
    ];

    for (int col = 0; col < n; col++) {
      int pivot = col;
      for (int row = col + 1; row < n; row++) {
        if (aug[row][col].abs() > aug[pivot][col].abs()) pivot = row;
      }
      if (aug[pivot][col].abs() < 1e-12) {
        throw const SolverException('Matrix is singular (no unique solution).');
      }
      if (pivot != col) {
        final tmp = aug[col];
        aug[col] = aug[pivot];
        aug[pivot] = tmp;
      }
      for (int row = col + 1; row < n; row++) {
        final factor = aug[row][col] / aug[col][col];
        for (int j = col; j <= n; j++) {
          aug[row][j] -= factor * aug[col][j];
        }
      }
    }

    steps.add(CalculationStep(
      stepNumber: 2,
      title: 'Upper Triangular Row-Echelon Form',
      explanation: 'Eliminate entries below the main diagonal.',
      latex: _matrixToLatex(aug),
    ));

    final x = List<double>.filled(n, 0);
    for (int i = n - 1; i >= 0; i--) {
      double sum = aug[i][n];
      for (int j = i + 1; j < n; j++) {
        sum -= aug[i][j] * x[j];
      }
      x[i] = sum / aug[i][i];
    }

    final solLatex = x
        .asMap()
        .entries
        .map((e) => 'x_${e.key + 1} = ${NumberFormatter.format(e.value)}')
        .join(', \\quad ');
    steps.add(CalculationStep(
      stepNumber: 3,
      title: 'Back-Substitution Solution',
      explanation: 'Solve bottom-to-top for each unknown.',
      latex: solLatex,
      isFinal: true,
    ));

    return CalculationResult(
      value: x.map(NumberFormatter.format).join(', '),
      formattedValue: x.map(NumberFormatter.format).join(', '),
      latexResult: solLatex,
      steps: steps,
    );
  }

  CalculationResult<String> _solveMatrix(List<List<double>> rows) {
    final det = _determinant(rows);
    final steps = <CalculationStep>[
      CalculationStep(
        stepNumber: 1,
        title: 'Input Matrix A',
        explanation: 'Compute determinant and inverse of ${rows.length}×${rows.length} matrix.',
        latex: 'A = ${_matrixToLatex(rows)}',
      ),
      CalculationStep(
        stepNumber: 2,
        title: 'Determinant',
        explanation: 'Evaluate det(A).',
        latex: '\\det(A) = ${NumberFormatter.format(det)}',
      ),
    ];

    String invLatex = r'\text{Singular (no inverse)}';
    if (det.abs() > 1e-12) {
      final inv = Matrix.fromList(rows).inverse();
      final invRows = List.generate(
        inv.rowCount,
        (r) => List.generate(inv.columnCount, (c) => inv[r][c]),
      );
      invLatex = 'A^{-1} = ${_matrixToLatex(invRows)}';
    }

    steps.add(CalculationStep(
      stepNumber: 3,
      title: 'Inverse Matrix',
      explanation: 'Compute A⁻¹ where A · A⁻¹ = I.',
      latex: invLatex,
      isFinal: true,
    ));

    return CalculationResult(
      value: 'det(A) = ${NumberFormatter.format(det)}',
      formattedValue: 'det(A) = ${NumberFormatter.format(det)}',
      latexResult: '\\det(A) = ${NumberFormatter.format(det)}',
      steps: steps,
    );
  }

  double _determinant(List<List<double>> matrix) {
    final n = matrix.length;
    final a = List.generate(n, (i) => [...matrix[i]]);
    double det = 1.0;
    for (int col = 0; col < n; col++) {
      int pivot = col;
      for (int row = col + 1; row < n; row++) {
        if (a[row][col].abs() > a[pivot][col].abs()) pivot = row;
      }
      if (a[pivot][col].abs() < 1e-12) return 0.0;
      if (pivot != col) {
        final tmp = a[col];
        a[col] = a[pivot];
        a[pivot] = tmp;
        det = -det;
      }
      det *= a[col][col];
      for (int row = col + 1; row < n; row++) {
        final factor = a[row][col] / a[col][col];
        for (int j = col + 1; j < n; j++) {
          a[row][j] -= factor * a[col][j];
        }
      }
    }
    return det;
  }

  CalculationResult<String> _solveVectors(List<double> uList, List<double> vList) {
    final u = Vector.fromList(uList);
    final v = Vector.fromList(vList);
    final dot = u.dot(v);
    final magU = u.norm();
    final magV = v.norm();
    final angleDeg = (magU > 0 && magV > 0)
        ? math.acos((dot / (magU * magV)).clamp(-1.0, 1.0)) * 180 / math.pi
        : 0.0;

    final cross = (uList.length == 3 && vList.length == 3)
        ? [
            uList[1] * vList[2] - uList[2] * vList[1],
            uList[2] * vList[0] - uList[0] * vList[2],
            uList[0] * vList[1] - uList[1] * vList[0],
          ]
        : <double>[];

    final crossStr = cross.isEmpty
        ? ''
        : ', \\quad \\mathbf{u} \\times \\mathbf{v} = \\langle ${cross.map(NumberFormatter.format).join(", ")} \\rangle';

    final finalLatex = '\\mathbf{u}\\cdot\\mathbf{v} = ${NumberFormatter.format(dot)}$crossStr';
    return CalculationResult(
      value: 'Dot: ${NumberFormatter.format(dot)}',
      formattedValue: 'Dot: ${NumberFormatter.format(dot)}, Angle: ${NumberFormatter.format(angleDeg)}°',
      latexResult: finalLatex,
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Vector Magnitudes',
          explanation: 'Compute Euclidean norms ||u|| and ||v||.',
          latex: '\\|\\mathbf{u}\\| = ${NumberFormatter.format(magU)}, \\quad \\|\\mathbf{v}\\| = ${NumberFormatter.format(magV)}',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Dot Product, Cross Product & Angle',
          explanation: 'Angle θ = arccos((u·v)/(||u|| ||v||)) = ${NumberFormatter.format(angleDeg)}°.',
          latex: finalLatex,
          isFinal: true,
        ),
      ],
    );
  }

  CalculationResult<String> _solveSeries(String expr, int start, int end, {required bool isProduct}) {
    final ast = ExprParser.parse(expr);
    double acc = isProduct ? 1.0 : 0.0;
    final previewTerms = <String>[];

    for (int k = start; k <= end; k++) {
      final term = AstEvaluator.eval(ast, vars: {'k': k.toDouble(), 'x': k.toDouble()});
      if (isProduct) {
        acc *= term;
      } else {
        acc += term;
      }
      if (previewTerms.length < 5) previewTerms.add(NumberFormatter.format(term));
    }

    final symbol = isProduct ? r'\prod' : r'\sum';
    final joiner = isProduct ? r' \times ' : ' + ';
    final expansion = previewTerms.join(joiner) + (end - start >= 5 ? '$joiner\\dots' : '');
    final ans = NumberFormatter.format(acc);

    return CalculationResult(
      value: ans,
      formattedValue: ans,
      latexResult: '${symbol}_{k=$start}^{$end} (${ast.toLatex()}) = $ans',
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: isProduct ? 'Expand Product Terms' : 'Expand Summation Terms',
          explanation: 'Evaluate f(k) from k = $start to $end.',
          latex: '${symbol}_{k=$start}^{$end} (${ast.toLatex()}) = $expansion',
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Final Accumulated Value',
          explanation: 'Total across ${end - start + 1} terms.',
          latex: '= $ans',
          isFinal: true,
        ),
      ],
    );
  }

  String _matrixToLatex(List<List<double>> rows) {
    final body = rows
        .map((r) => r.map(NumberFormatter.format).join(' & '))
        .join(r' \\ ');
    return '\\begin{bmatrix} $body \\end{bmatrix}';
  }
}