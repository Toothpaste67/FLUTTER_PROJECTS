import 'dart:math' as math;
import '../../core/models/base_solver.dart';
import '../../core/models/calculation_result.dart';
import '../../core/models/calculation_step.dart';
import '../../core/models/solver_exception.dart';
import '../../core/units/physical_constants.dart';
import '../../core/utils/number_formatter.dart';

enum PhysicsTopic {
  suvatKinematics('SUVAT Kinematics (v, s)'),
  projectileMotion('Projectile Motion (Range, Max Height)'),
  kineticEnergyWork('Kinetic Energy & Momentum (K, p)'),
  snellsLaw("Snell's Law of Refraction (θ₂)"),
  heatTransfer('Thermal Heat Transfer (Q = mcΔT)'),
  ohmsLaw("Ohm's Law & Electric Power (I, P)"),
  coulombsLaw("Coulomb's Electrostatic Force (F)"),
  escapeVelocity('Gravitational Escape Velocity (vₑ)'),
  photonEnergy('Planck Photon Energy (E = hf)');

  final String label;
  const PhysicsTopic(this.label);
}

class PhysicsInput {
  final PhysicsTopic topic;
  final double a;
  final double b;
  final double c;

  const PhysicsInput({
    required this.topic,
    this.a = 10,
    this.b = 30,
    this.c = 5,
  });
}

class PhysicsSolver extends BaseSolver<PhysicsInput, double> {
  const PhysicsSolver();

  @override
  String get name => 'Multi-Domain Physics Solver';

  @override
  String get baseFormulaLatex => r'v = u + at, \quad K = \frac{1}{2}mv^2, \quad E = hf';

  @override
  void validate(PhysicsInput input) {
    if (input.topic == PhysicsTopic.snellsLaw && input.b == 0) {
      throw const SolverException('Refractive index n₂ cannot be zero.');
    }
    if (input.topic == PhysicsTopic.ohmsLaw && input.b == 0) {
      throw const SolverException('Resistance R cannot be zero.');
    }
    if (input.topic == PhysicsTopic.coulombsLaw && input.c == 0) {
      throw const SolverException('Distance r cannot be zero.');
    }
    if (input.topic == PhysicsTopic.escapeVelocity && input.b <= 0) {
      throw const SolverException('Radius r must be > 0.');
    }
  }

  @override
  CalculationResult<double> compute(PhysicsInput input) {
    final g = PhysicalConstants.standardGravity.value;
    final aFmt = NumberFormatter.format(input.a);
    final bFmt = NumberFormatter.format(input.b);
    final cFmt = NumberFormatter.format(input.c);

    switch (input.topic) {
      case PhysicsTopic.suvatKinematics:
        // a = u (m/s), b = a (m/s^2), c = t (s) -> v and s
        final v = input.a + input.b * input.c;
        final s = input.a * input.c + 0.5 * input.b * input.c * input.c;
        return _build(
          val: s,
          unit: 'm',
          formula: r'v = u + at, \quad s = ut + \frac{1}{2}at^2',
          sub: 'v = $aFmt + ($bFmt)($cFmt) = ${NumberFormatter.format(v)}\\text{ m/s}',
          inter: 's = ($aFmt)($cFmt) + \\frac{1}{2}($bFmt)($cFmt)^2 = ${NumberFormatter.format(s)}\\text{ m}',
        );

      case PhysicsTopic.projectileMotion:
        // a = v0 (m/s), b = launch angle (deg)
        final rad = input.b * math.pi / 180.0;
        final range = (input.a * input.a * math.sin(2 * rad)) / g;
        final maxH = math.pow(input.a * math.sin(rad), 2) / (2 * g);
        return _build(
          val: range,
          unit: 'm',
          formula: r'R = \frac{v_0^2 \sin(2\theta)}{g}, \quad H_{\max} = \frac{(v_0 \sin\theta)^2}{2g}',
          sub: 'R = \\frac{($aFmt)^2 \\sin(${NumberFormatter.format(2 * input.b)}^\\circ)}{9.80665}',
          inter: 'R = ${NumberFormatter.format(range)}\\text{ m}, \\quad H_{\\max} = ${NumberFormatter.format(maxH)}\\text{ m}',
        );

      case PhysicsTopic.kineticEnergyWork:
        // a = mass (kg), b = velocity (m/s)
        final ke = 0.5 * input.a * input.b * input.b;
        final p = input.a * input.b;
        return _build(
          val: ke,
          unit: 'J',
          formula: r'K = \frac{1}{2}mv^2, \quad p = mv',
          sub: 'K = \\frac{1}{2}($aFmt\\text{ kg})($bFmt\\text{ m/s})^2',
          inter: 'K = ${NumberFormatter.format(ke)}\\text{ J}, \\quad p = ${NumberFormatter.format(p)}\\text{ kg}\\cdot\\text{m/s}',
        );

      case PhysicsTopic.snellsLaw:
        // a = n1, b = n2, c = theta1 (deg) -> theta2 (deg)
        final sinT2 = (input.a / input.b) * math.sin(input.c * math.pi / 180.0);
        if (sinT2.abs() > 1.0) {
          throw const SolverException('Total internal reflection occurs (sin θ₂ > 1).');
        }
        final t2 = math.asin(sinT2) * 180.0 / math.pi;
        return _build(
          val: t2,
          unit: '°',
          formula: r'n_1 \sin\theta_1 = n_2 \sin\theta_2',
          sub: '\\sin\\theta_2 = \\frac{$aFmt}{$bFmt}\\sin($cFmt^\\circ) = ${NumberFormatter.format(sinT2)}',
          inter: '\\theta_2 = \\sin^{-1}(${NumberFormatter.format(sinT2)}) = ${NumberFormatter.format(t2)}^\\circ',
        );

      case PhysicsTopic.heatTransfer:
        // a = mass (kg), b = specific heat c (J/kg·K), c = ΔT (K)
        final q = input.a * input.b * input.c;
        return _build(
          val: q,
          unit: 'J',
          formula: r'Q = mc\Delta T',
          sub: 'Q = ($aFmt\\text{ kg})($bFmt\\text{ J/(kg}\\cdot\\text{K)})($cFmt\\text{ K})',
          inter: 'Q = ${NumberFormatter.format(q)}\\text{ J}',
        );

      case PhysicsTopic.ohmsLaw:
        // a = Voltage V (V), b = Resistance R (Ω) -> Current I (A) & Power P (W)
        final current = input.a / input.b;
        final power = input.a * current;
        return _build(
          val: current,
          unit: 'A',
          formula: r'I = \frac{V}{R}, \quad P = VI',
          sub: 'I = \\frac{$aFmt\\text{ V}}{$bFmt\\text{ }\\Omega}',
          inter: 'I = ${NumberFormatter.format(current)}\\text{ A}, \\quad P = ${NumberFormatter.format(power)}\\text{ W}',
        );

      case PhysicsTopic.coulombsLaw:
        // a = q1 (C), b = q2 (C), c = r (m)
        const k = 8.9875517923e9;
        final force = (k * input.a.abs() * input.b.abs()) / (input.c * input.c);
        return _build(
          val: force,
          unit: 'N',
          formula: r'F = k_e \frac{|q_1 q_2|}{r^2}',
          sub: 'F = (8.988 \\times 10^9)\\frac{|($aFmt)($bFmt)|}{($cFmt)^2}',
          inter: 'F = ${NumberFormatter.format(force)}\\text{ N}',
        );

      case PhysicsTopic.escapeVelocity:
        // a = Mass M (kg), b = Radius r (m)
        final bigG = PhysicalConstants.gravitational.value;
        final ve = math.sqrt((2 * bigG * input.a) / input.b);
        return _build(
          val: ve,
          unit: 'm/s',
          formula: r'v_e = \sqrt{\frac{2GM}{r}}',
          sub: 'v_e = \\sqrt{\\frac{2(6.674 \\times 10^{-11})($aFmt)}{$bFmt}}',
          inter: 'v_e = ${NumberFormatter.format(ve)}\\text{ m/s}',
        );

      case PhysicsTopic.photonEnergy:
        // a = frequency f (Hz)
        final h = PhysicalConstants.planck.value;
        final energy = h * input.a;
        return _build(
          val: energy,
          unit: 'J',
          formula: r'E = hf',
          sub: 'E = (6.626 \\times 10^{-34}\\text{ J}\\cdot\\text{s})($aFmt\\text{ Hz})',
          inter: 'E = ${NumberFormatter.format(energy)}\\text{ J}',
        );
    }
  }

  CalculationResult<double> _build({
    required double val,
    required String unit,
    required String formula,
    required String sub,
    required String inter,
  }) {
    final fmt = NumberFormatter.format(val);
    return CalculationResult<double>(
      value: val,
      formattedValue: '$fmt $unit',
      latexResult: '$fmt\\ \\text{$unit}',
      unit: unit,
      steps: [
        CalculationStep(
          stepNumber: 1,
          title: 'Base Physics Equation',
          explanation: 'State canonical SI equation.',
          latex: formula,
        ),
        CalculationStep(
          stepNumber: 2,
          title: 'Substitute SI Quantities',
          explanation: 'Plug given measurements into the formula.',
          latex: sub,
        ),
        CalculationStep(
          stepNumber: 3,
          title: 'Final Result',
          explanation: 'Evaluated quantity with SI units.',
          latex: inter,
          isFinal: true,
        ),
      ],
    );
  }
}