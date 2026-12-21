import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Scientific Calculator',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepOrange,
          brightness: Brightness.dark,
        ),
      ),
      home: const CalculatorScreen(),
    );
  }
}

class _Fraction {
  final int num;
  final int den;

  factory _Fraction(int numerator, int denominator) {
    if (denominator == 0) {
      throw ArgumentError('Denominator cannot be zero');
    }
    if (numerator == 0) {
      return const _Fraction._raw(0, 1);
    }
    int n = numerator;
    int d = denominator;
    if (d < 0) {
      n = -n;
      d = -d;
    }
    final g = _gcd(n.abs(), d);
    return _Fraction._raw(n ~/ g, d ~/ g);
  }

  const _Fraction._raw(this.num, this.den);

  static int _gcd(int a, int b) {
    while (b != 0) {
      final t = b;
      b = a % b;
      a = t;
    }
    return a == 0 ? 1 : a;
  }

  double toDouble() => num / den;

  bool get isWithinSafeRange => num.abs() <= 100000000 && den <= 100000000;

  _Fraction? add(_Fraction other) {
    final res = _Fraction(num * other.den + other.num * den, den * other.den);
    return res.isWithinSafeRange ? res : null;
  }

  _Fraction? subtract(_Fraction other) {
    final res = _Fraction(num * other.den - other.num * den, den * other.den);
    return res.isWithinSafeRange ? res : null;
  }

  _Fraction? multiply(_Fraction other) {
    final res = _Fraction(num * other.num, den * other.den);
    return res.isWithinSafeRange ? res : null;
  }

  _Fraction? divide(_Fraction other) {
    if (other.num == 0) return null;
    final res = _Fraction(num * other.den, den * other.num);
    return res.isWithinSafeRange ? res : null;
  }

  _Fraction? pow(int exponent) {
    if (exponent == 0) return const _Fraction._raw(1, 1);
    if (exponent > 12 || exponent < -12) return null;
    final absExp = exponent.abs();
    final nPow = math.pow(num, absExp).toInt();
    final dPow = math.pow(den, absExp).toInt();
    final res = exponent > 0 ? _Fraction(nPow, dPow) : _Fraction(dPow, nPow);
    return res.isWithinSafeRange ? res : null;
  }

  _Fraction negate() => _Fraction._raw(-num, den);

  _Fraction abs() => _Fraction._raw(num.abs(), den);

  String toImproperString() {
    if (den == 1) return '$num';
    return '$num/$den';
  }

  String toMixedString() {
    if (den == 1 || num.abs() < den) return toImproperString();
    final whole = num ~/ den;
    final rem = num.abs() % den;
    if (rem == 0) return '$whole';
    return '$whole $rem/$den';
  }

  static _Fraction? tryParse(String text) {
    final clean = text.trim();
    if (clean.isEmpty || clean == 'Error') return null;

    if (clean.contains('/')) {
      final parts = clean.split('/');
      if (parts.length == 2) {
        final n = int.tryParse(parts[0]);
        final d = int.tryParse(parts[1]);
        if (n == null || d == null || d == 0) return null;
        final res = _Fraction(n, d);
        return res.isWithinSafeRange ? res : null;
      } else if (parts.length == 3) {
        final w = int.tryParse(parts[0]);
        final n = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (w == null || n == null || d == null || d == 0 || n < 0) {
          return null;
        }
        final isNeg = parts[0].startsWith('-') || w < 0;
        final totalNum = isNeg ? (w * d - n) : (w * d + n);
        final res = _Fraction(totalNum, d);
        return res.isWithinSafeRange ? res : null;
      }
      return null;
    }

    if (clean.contains('e') || clean.contains('E')) return null;

    if (clean.contains('.')) {
      final parts = clean.split('.');
      if (parts.length != 2 || parts[1].length > 7) return null;
      final isNeg = clean.startsWith('-');
      final wholeStr = parts[0].replaceFirst('-', '');
      final whole = wholeStr.isEmpty ? 0 : int.tryParse(wholeStr);
      final frac = parts[1].isEmpty ? 0 : int.tryParse(parts[1]);
      if (whole == null || frac == null) return null;
      final scale = math.pow(10, parts[1].length).toInt();
      final totalNum = whole * scale + frac;
      final res = _Fraction(isNeg ? -totalNum : totalNum, scale);
      return res.isWithinSafeRange ? res : null;
    }

    final intVal = int.tryParse(clean);
    if (intVal == null || intVal.abs() > 100000000) return null;
    return _Fraction._raw(intVal, 1);
  }

  static _Fraction? fromDouble(double value, {int maxDenominator = 10000}) {
    if (value.isNaN || value.isInfinite || value.abs() > 1000000) return null;
    if (value == 0) return const _Fraction._raw(0, 1);

    final sign = value < 0 ? -1 : 1;
    final x = value.abs();

    int h1 = 1, h2 = 0;
    int k1 = 0, k2 = 1;
    double b = x;

    for (int i = 0; i < 20; i++) {
      final a = b.floor();
      final h = a * h1 + h2;
      final k = a * k1 + k2;
      if (k > maxDenominator) break;
      h2 = h1;
      h1 = h;
      k2 = k1;
      k1 = k;
      final diff = b - a;
      if (diff < 1e-12) break;
      b = 1.0 / diff;
    }

    if (k1 == 0) return null;
    final approx = h1 / k1;
    if ((x - approx).abs() < 1e-8) {
      return _Fraction(sign * h1, k1);
    }
    return null;
  }
}

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _display = '0';
  String _equation = '';
  double? _firstOperand;
  _Fraction? _firstFraction;
  _Fraction? _currentFraction;
  String? _operator;
  bool _shouldResetDisplay = false;
  bool _isScientific = true;
  bool _isDegrees = true;
  bool _isInverse = false;
  bool _isFractionMode = true;
  // 0 = improper (5/4), 1 = mixed (1 1/4), 2 = decimal (1.25)
  int _fractionStyle = 0;

  static const List<List<String>> _standardRows = [
    ['C', '⌫', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '-'],
    ['1', '2', '3', '+'],
    ['±', '0', '.', '='],
  ];

  List<List<String>> get _scientificRows => [
        [
          'INV',
          _isInverse ? 'sin⁻¹' : 'sin',
          _isInverse ? 'cos⁻¹' : 'cos',
          _isInverse ? 'tan⁻¹' : 'tan',
          _isDegrees ? 'DEG' : 'RAD',
        ],
        [
          'x²',
          'x³',
          'xʸ',
          _isInverse ? 'eˣ' : 'ln',
          _isInverse ? '10ˣ' : 'log',
        ],
        [
          '√',
          '³√',
          'ʸ√x',
          '1/x',
          'x!',
        ],
        [
          'a/b',
          'F⇔D',
          'π',
          'e',
          '|x|',
        ],
      ];

  double? _parseCurrentDouble() {
    if (_display == 'Error') return null;
    final frac = _Fraction.tryParse(_display);
    if (frac != null) return frac.toDouble();
    return double.tryParse(_display);
  }

  _Fraction? _parseCurrentFraction() {
    if (_currentFraction != null) return _currentFraction;
    return _Fraction.tryParse(_display);
  }

  void _applyResult({
    required double numericValue,
    _Fraction? exactFraction,
    bool preferFraction = false,
  }) {
    if (numericValue.isNaN || numericValue.isInfinite) {
      _setError();
      return;
    }

    final resolvedFraction = exactFraction ??
        ((_isFractionMode || preferFraction)
            ? _Fraction.fromDouble(numericValue)
            : null);

    _currentFraction = resolvedFraction;

    if (resolvedFraction != null && (_isFractionMode || preferFraction)) {
      if (_fractionStyle == 2) {
        _fractionStyle = 0;
      }
      _display = _formatFractionByStyle(resolvedFraction, numericValue);
    } else {
      _display = _formatNumber(numericValue);
    }
    _shouldResetDisplay = true;
  }

  String _formatFractionByStyle(_Fraction frac, double fallbackDouble) {
    if (_fractionStyle == 1) return frac.toMixedString();
    if (_fractionStyle == 2) return _formatNumber(fallbackDouble);
    return frac.toImproperString();
  }

  void _onButtonPressed(String value) {
    setState(() {
      switch (value) {
        case 'C':
          _clearAll();
          break;
        case '⌫':
          _backspace();
          break;
        case '±':
          _toggleSign();
          break;
        case '%':
          _applyPercentage();
          break;
        case '+':
        case '-':
        case '×':
        case '÷':
          _setOperator(value);
          break;
        case 'xʸ':
          _setOperator('^');
          break;
        case 'ʸ√x':
          _setOperator('ʸ√');
          break;
        case '=':
          _calculateResult();
          break;
        case '.':
          _appendDecimal();
          break;
        case 'a/b':
          _appendFractionSlash();
          break;
        case 'F⇔D':
          _toggleFractionDecimalView();
          break;
        case 'INV':
          _isInverse = !_isInverse;
          break;
        case 'DEG':
        case 'RAD':
          _isDegrees = !_isDegrees;
          break;
        case 'π':
          _currentFraction = null;
          _display = _formatNumber(math.pi);
          _shouldResetDisplay = true;
          break;
        case 'e':
          _currentFraction = null;
          _display = _formatNumber(math.e);
          _shouldResetDisplay = true;
          break;
        case 'sin':
        case 'sin⁻¹':
        case 'cos':
        case 'cos⁻¹':
        case 'tan':
        case 'tan⁻¹':
        case 'ln':
        case 'eˣ':
        case 'log':
        case '10ˣ':
        case 'x²':
        case 'x³':
        case '√':
        case '³√':
        case '1/x':
        case 'x!':
        case '|x|':
          _applyUnaryOperation(value);
          break;
        default:
          _appendDigit(value);
      }
    });
  }

  void _setError() {
    _display = 'Error';
    _equation = '';
    _firstOperand = null;
    _firstFraction = null;
    _currentFraction = null;
    _operator = null;
    _shouldResetDisplay = true;
  }

  void _clearAll() {
    _display = '0';
    _equation = '';
    _firstOperand = null;
    _firstFraction = null;
    _currentFraction = null;
    _operator = null;
    _shouldResetDisplay = false;
  }

  void _backspace() {
    if (_display == 'Error' || _shouldResetDisplay) {
      _display = '0';
      _currentFraction = null;
      _shouldResetDisplay = false;
      return;
    }
    _currentFraction = null;
    if (_display.length <= 1 ||
        (_display.length == 2 && _display.startsWith('-'))) {
      _display = '0';
    } else {
      _display = _display.substring(0, _display.length - 1);
    }
  }

  void _toggleSign() {
    if (_display == '0' || _display == 'Error') return;
    if (_currentFraction != null) {
      _currentFraction = _currentFraction!.negate();
      _display = _formatFractionByStyle(
        _currentFraction!,
        _currentFraction!.toDouble(),
      );
      return;
    }
    if (_display.startsWith('-')) {
      _display = _display.substring(1);
    } else {
      _display = '-$_display';
    }
  }

  void _applyPercentage() {
    if (_display == 'Error') return;
    final frac = _parseCurrentFraction();
    if (frac != null) {
      final resFrac = frac.divide(const _Fraction._raw(100, 1));
      if (resFrac != null) {
        _applyResult(
          numericValue: resFrac.toDouble(),
          exactFraction: resFrac,
          preferFraction: _display.contains('/'),
        );
        return;
      }
    }
    final current = _parseCurrentDouble();
    if (current == null) return;
    _currentFraction = null;
    _display = _formatNumber(current / 100);
  }

  void _appendFractionSlash() {
    if (_shouldResetDisplay || _display == 'Error') {
      _display = '0/';
      _currentFraction = null;
      _shouldResetDisplay = false;
      return;
    }
    if (_display.contains('.') ||
        _display.contains('e') ||
        _display.contains(' ')) {
      return;
    }
    final slashCount = '/'.allMatches(_display).length;
    if (slashCount < 2 && !_display.endsWith('/')) {
      _display += '/';
      _currentFraction = null;
    }
  }

  void _toggleFractionDecimalView() {
    if (_display == 'Error') return;

    if (_currentFraction == null) {
      final parsed = _Fraction.tryParse(_display);
      if (parsed != null) {
        _currentFraction = parsed;
      } else {
        final val = _parseCurrentDouble();
        if (val == null) return;
        _currentFraction = _Fraction.fromDouble(val);
      }
    }

    final frac = _currentFraction;
    if (frac == null) return;

    final hasMixedForm = frac.den != 1 && frac.num.abs() > frac.den;
    if (_fractionStyle == 0) {
      _fractionStyle = hasMixedForm ? 1 : 2;
    } else if (_fractionStyle == 1) {
      _fractionStyle = 2;
    } else {
      _fractionStyle = 0;
    }

    _display = _formatFractionByStyle(frac, frac.toDouble());
  }

  double _snapNearInteger(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 1e-11) return rounded;
    return value;
  }

  void _applyUnaryOperation(String op) {
    if (_display == 'Error') return;
    final current = _parseCurrentDouble();
    if (current == null) return;

    final currentFrac = _parseCurrentFraction();
    final isFracInput = _display.contains('/');
    final formattedInput =
        isFracInput ? _display : _formatNumber(current);

    double result;
    _Fraction? exactFrac;
    String expr;

    switch (op) {
      case 'sin':
        final rad = _isDegrees ? current * math.pi / 180 : current;
        result = math.sin(rad);
        expr = 'sin($formattedInput)';
        break;
      case 'sin⁻¹':
        if (current < -1 || current > 1) {
          _setError();
          return;
        }
        final rad = math.asin(current);
        result = _isDegrees ? rad * 180 / math.pi : rad;
        expr = 'sin⁻¹($formattedInput)';
        break;
      case 'cos':
        final rad = _isDegrees ? current * math.pi / 180 : current;
        result = math.cos(rad);
        expr = 'cos($formattedInput)';
        break;
      case 'cos⁻¹':
        if (current < -1 || current > 1) {
          _setError();
          return;
        }
        final rad = math.acos(current);
        result = _isDegrees ? rad * 180 / math.pi : rad;
        expr = 'cos⁻¹($formattedInput)';
        break;
      case 'tan':
        final rad = _isDegrees ? current * math.pi / 180 : current;
        if (math.cos(rad).abs() < 1e-12) {
          _setError();
          return;
        }
        result = math.tan(rad);
        expr = 'tan($formattedInput)';
        break;
      case 'tan⁻¹':
        final rad = math.atan(current);
        result = _isDegrees ? rad * 180 / math.pi : rad;
        expr = 'tan⁻¹($formattedInput)';
        break;
      case 'ln':
        if (current <= 0) {
          _setError();
          return;
        }
        result = math.log(current);
        expr = 'ln($formattedInput)';
        break;
      case 'eˣ':
        result = math.exp(current);
        expr = 'e^($formattedInput)';
        break;
      case 'log':
        if (current <= 0) {
          _setError();
          return;
        }
        result = math.log(current) / math.ln10;
        expr = 'log($formattedInput)';
        break;
      case '10ˣ':
        result = math.pow(10, current).toDouble();
        if (current == current.truncateToDouble() &&
            current >= -7 &&
            current <= 7) {
          exactFrac = const _Fraction._raw(10, 1).pow(current.toInt());
        }
        expr = '10^($formattedInput)';
        break;
      case 'x²':
        result = current * current;
        exactFrac = currentFrac?.pow(2);
        expr = '($formattedInput)²';
        break;
      case 'x³':
        result = current * current * current;
        exactFrac = currentFrac?.pow(3);
        expr = '($formattedInput)³';
        break;
      case '√':
        if (current < 0) {
          _setError();
          return;
        }
        result = _snapNearInteger(math.sqrt(current));
        expr = '√($formattedInput)';
        break;
      case '³√':
        result = _snapNearInteger(
          current < 0
              ? -math.pow(-current, 1 / 3).toDouble()
              : math.pow(current, 1 / 3).toDouble(),
        );
        expr = '³√($formattedInput)';
        break;
      case '1/x':
        if (current == 0) {
          _setError();
          return;
        }
        result = 1 / current;
        if (currentFrac != null && currentFrac.num != 0) {
          exactFrac = _Fraction(currentFrac.den, currentFrac.num);
        }
        expr = '1/($formattedInput)';
        break;
      case '|x|':
        result = current.abs();
        exactFrac = currentFrac?.abs();
        expr = '|$formattedInput|';
        break;
      case 'x!':
        if (current < 0 ||
            current != current.truncateToDouble() ||
            current > 170) {
          _setError();
          return;
        }
        result = _factorial(current.toInt());
        if (current <= 12) {
          exactFrac = _Fraction(result.toInt(), 1);
        }
        expr = '$formattedInput!';
        break;
      default:
        return;
    }

    if (_operator == null) {
      _equation = expr;
    }
    _applyResult(
      numericValue: result,
      exactFraction: exactFrac,
      preferFraction: isFracInput,
    );
  }

  double _factorial(int n) {
    double acc = 1;
    for (int i = 2; i <= n; i++) {
      acc *= i;
    }
    return acc;
  }

  void _setOperator(String nextOperator) {
    if (_display == 'Error') return;

    if (_firstOperand != null && _operator != null && !_shouldResetDisplay) {
      _calculateResult();
    }

    final val = _parseCurrentDouble();
    if (val == null) return;

    _firstOperand = val;
    _firstFraction = _parseCurrentFraction();
    _operator = nextOperator;

    final leftLabel = (_firstFraction != null &&
            (_isFractionMode || _display.contains('/')))
        ? _firstFraction!.toImproperString()
        : _formatNumber(val);
    _equation = '$leftLabel $nextOperator';
    _shouldResetDisplay = true;
  }

  void _calculateResult() {
    if (_firstOperand == null || _operator == null) return;

    final secondOperand = _parseCurrentDouble();
    if (secondOperand == null) return;

    final secondFraction = _parseCurrentFraction();
    final usedFractionInput =
        (_firstFraction != null && _firstFraction!.den != 1) ||
            (secondFraction != null && secondFraction.den != 1) ||
            _display.contains('/');

    double result;
    _Fraction? exactFrac;

    switch (_operator) {
      case '+':
        result = _firstOperand! + secondOperand;
        if (_firstFraction != null && secondFraction != null) {
          exactFrac = _firstFraction!.add(secondFraction);
        }
        break;
      case '-':
        result = _firstOperand! - secondOperand;
        if (_firstFraction != null && secondFraction != null) {
          exactFrac = _firstFraction!.subtract(secondFraction);
        }
        break;
      case '×':
        result = _firstOperand! * secondOperand;
        if (_firstFraction != null && secondFraction != null) {
          exactFrac = _firstFraction!.multiply(secondFraction);
        }
        break;
      case '÷':
        if (secondOperand == 0) {
          _setError();
          return;
        }
        result = _firstOperand! / secondOperand;
        if (_firstFraction != null && secondFraction != null) {
          exactFrac = _firstFraction!.divide(secondFraction);
        }
        break;
      case '^':
        result = _snapNearInteger(
          math.pow(_firstOperand!, secondOperand).toDouble(),
        );
        if (_firstFraction != null &&
            secondOperand == secondOperand.truncateToDouble()) {
          exactFrac = _firstFraction!.pow(secondOperand.toInt());
        }
        break;
      case 'ʸ√':
        if (secondOperand == 0) {
          _setError();
          return;
        }
        if (_firstOperand! < 0) {
          if (secondOperand == secondOperand.truncateToDouble() &&
              secondOperand.toInt().isOdd) {
            result = _snapNearInteger(
              -math.pow(-_firstOperand!, 1 / secondOperand).toDouble(),
            );
          } else {
            _setError();
            return;
          }
        } else {
          result = _snapNearInteger(
            math.pow(_firstOperand!, 1 / secondOperand).toDouble(),
          );
        }
        break;
      default:
        return;
    }

    if (result.isNaN || result.isInfinite) {
      _setError();
      return;
    }

    final leftLabel =
        (_firstFraction != null && (_isFractionMode || usedFractionInput))
            ? _firstFraction!.toImproperString()
            : _formatNumber(_firstOperand!);
    final rightLabel =
        (secondFraction != null && (_isFractionMode || usedFractionInput))
            ? secondFraction.toImproperString()
            : _formatNumber(secondOperand);

    _equation = '$leftLabel $_operator $rightLabel =';
    _applyResult(
      numericValue: result,
      exactFraction: exactFrac,
      preferFraction: usedFractionInput,
    );
    _firstOperand = null;
    _firstFraction = null;
    _operator = null;
  }

  void _appendDecimal() {
    if (_shouldResetDisplay || _display == 'Error') {
      _display = '0.';
      _currentFraction = null;
      _shouldResetDisplay = false;
      return;
    }
    if (_display.contains('/')) return;
    if (!_display.contains('.')) {
      _display += '.';
      _currentFraction = null;
    }
  }

  void _appendDigit(String digit) {
    if (_display == '0' || _shouldResetDisplay || _display == 'Error') {
      _display = digit;
      _currentFraction = null;
      _shouldResetDisplay = false;
    } else {
      _display += digit;
      _currentFraction = null;
    }
  }

  String _formatNumber(double value) {
    if (value.isNaN || value.isInfinite) return 'Error';
    if (value.abs() < 1e-12) return '0';
    if (value.abs() >= 1e12 || (value != 0 && value.abs() < 1e-7)) {
      return value
          .toStringAsExponential(6)
          .replaceAll(RegExp(r'\.?0+e'), 'e');
    }
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value
        .toStringAsFixed(8)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  String? get _alternatePreview {
    if (_display == 'Error') return null;
    final frac = _currentFraction ?? _Fraction.tryParse(_display);
    if (frac == null || frac.den == 1) return null;

    if (_display.contains('/')) {
      return '= ${_formatNumber(frac.toDouble())}';
    }
    return '= ${frac.toImproperString()}';
  }

  Color _buttonColor(String label, ColorScheme scheme, {bool isSci = false}) {
    if (label == '=') return scheme.primary;
    if (label == 'INV' && _isInverse) return scheme.tertiary;
    if (label == 'DEG' || label == 'RAD') return scheme.tertiaryContainer;
    if (label == 'a/b' || label == 'F⇔D') return scheme.secondaryContainer;
    if (label == '÷' || label == '×' || label == '-' || label == '+') {
      return scheme.secondaryContainer;
    }
    if (isSci || label == 'C' || label == '⌫' || label == '%') {
      return scheme.surfaceContainerHighest;
    }
    return scheme.surfaceContainerLow;
  }

  Color _textColor(String label, ColorScheme scheme) {
    if (label == '=') return scheme.onPrimary;
    if (label == 'INV' && _isInverse) return scheme.onTertiary;
    if (label == 'DEG' || label == 'RAD') return scheme.onTertiaryContainer;
    if (label == 'a/b' || label == 'F⇔D') return scheme.onSecondaryContainer;
    if (label == '÷' || label == '×' || label == '-' || label == '+') {
      return scheme.onSecondaryContainer;
    }
    if (label == 'C') return scheme.error;
    return scheme.onSurface;
  }

  Widget _buildButton(
    String label,
    ColorScheme colorScheme, {
    bool isSci = false,
  }) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.all(isSci ? 3.5 : 4.5),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _buttonColor(label, colorScheme, isSci: isSci),
            foregroundColor: _textColor(label, colorScheme),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(isSci ? 11 : 15),
            ),
            padding: EdgeInsets.zero,
          ),
          onPressed: () => _onButtonPressed(label),
          child: Text(
            label,
            style: TextStyle(
              fontSize: isSci ? 15 : 23,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final preview = _alternatePreview;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _isScientific = !_isScientific);
                        },
                        icon: Icon(
                          _isScientific
                              ? Icons.calculate_outlined
                              : Icons.science_outlined,
                          size: 19,
                        ),
                        label: Text(
                          _isScientific ? 'Standard' : 'Scientific',
                        ),
                      ),
                      Row(
                        children: [
                          FilterChip(
                            label: Text(
                              _isFractionMode ? 'FRAC: ON' : 'FRAC: OFF',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            selected: _isFractionMode,
                            onSelected: (selected) {
                              setState(() {
                                _isFractionMode = selected;
                                if (!selected && _currentFraction != null) {
                                  _display = _formatNumber(
                                    _currentFraction!.toDouble(),
                                  );
                                } else if (selected) {
                                  final frac = _currentFraction ??
                                      _Fraction.tryParse(_display) ??
                                      (_parseCurrentDouble() != null
                                          ? _Fraction.fromDouble(
                                              _parseCurrentDouble()!,
                                            )
                                          : null);
                                  if (frac != null && frac.den != 1) {
                                    _currentFraction = frac;
                                    _fractionStyle = 0;
                                    _display = frac.toImproperString();
                                  }
                                }
                              });
                            },
                          ),
                          if (_isScientific) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _isDegrees ? 'DEG' : 'RAD',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 6,
                    ),
                    alignment: Alignment.bottomRight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _equation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            _display,
                            style: const TextStyle(
                              fontSize: 50,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (preview != null)
                          Text(
                            preview,
                            style: TextStyle(
                              fontSize: 15,
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                if (_isScientific)
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                      child: Column(
                        children: _scientificRows.map((row) {
                          return Expanded(
                            child: Row(
                              children: row
                                  .map(
                                    (label) => _buildButton(
                                      label,
                                      colorScheme,
                                      isSci: true,
                                    ),
                                  )
                                  .toList(),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: Column(
                      children: _standardRows.map((row) {
                        return Expanded(
                          child: Row(
                            children: row
                                .map(
                                  (label) => _buildButton(label, colorScheme),
                                )
                                .toList(),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}