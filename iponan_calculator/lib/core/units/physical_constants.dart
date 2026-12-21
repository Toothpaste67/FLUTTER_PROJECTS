class PhysicalConstant {
  final String symbol;
  final String latexSymbol;
  final String name;
  final double value;
  final String unit;

  const PhysicalConstant({
    required this.symbol,
    required this.latexSymbol,
    required this.name,
    required this.value,
    required this.unit,
  });
}

class PhysicalConstants {
  static const speedOfLight = PhysicalConstant(
    symbol: 'c',
    latexSymbol: 'c',
    name: 'Speed of light in vacuum',
    value: 299792458,
    unit: 'm/s',
  );
  static const planck = PhysicalConstant(
    symbol: 'h',
    latexSymbol: 'h',
    name: 'Planck constant',
    value: 6.62607015e-34,
    unit: 'J·s',
  );
  static const avogadro = PhysicalConstant(
    symbol: 'NA',
    latexSymbol: 'N_A',
    name: 'Avogadro constant',
    value: 6.02214076e23,
    unit: 'mol⁻¹',
  );
  static const idealGas = PhysicalConstant(
    symbol: 'R',
    latexSymbol: 'R',
    name: 'Molar gas constant',
    value: 8.314462618,
    unit: 'J/(mol·K)',
  );
  static const idealGasAtm = PhysicalConstant(
    symbol: 'R_atm',
    latexSymbol: r'R_{\text{atm}}',
    name: 'Molar gas constant (L·atm)',
    value: 0.082057366,
    unit: 'L·atm/(mol·K)',
  );
  static const gravitational = PhysicalConstant(
    symbol: 'G',
    latexSymbol: 'G',
    name: 'Newtonian constant of gravitation',
    value: 6.67430e-11,
    unit: 'm³/(kg·s²)',
  );
  static const elementaryCharge = PhysicalConstant(
    symbol: 'e',
    latexSymbol: 'e',
    name: 'Elementary charge',
    value: 1.602176634e-19,
    unit: 'C',
  );
  static const standardGravity = PhysicalConstant(
    symbol: 'g',
    latexSymbol: 'g',
    name: 'Standard acceleration of gravity',
    value: 9.80665,
    unit: 'm/s²',
  );

  static const List<PhysicalConstant> all = [
    speedOfLight,
    planck,
    avogadro,
    idealGas,
    idealGasAtm,
    gravitational,
    elementaryCharge,
    standardGravity,
  ];
}