import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// Critically damped [SpringSimulation] physics curves for all bottom sheets,
/// floating glass toolbars, zoom snap-backs, and page transitions (Spec Section 2.2).
class DocSuiteSprings {
  DocSuiteSprings._();

  static const SpringDescription sheetSpring = SpringDescription(
    mass: 1.0,
    stiffness: 420.0,
    damping: 41.0, // ~critical damping 2*sqrt(k*m) = 40.98
  );

  static const SpringDescription toolbarSpring = SpringDescription(
    mass: 1.0,
    stiffness: 560.0,
    damping: 47.5, // ~critical damping 47.33
  );

  static const SpringDescription zoomSnapSpring = SpringDescription(
    mass: 1.0,
    stiffness: 480.0,
    damping: 44.0, // ~critical damping 43.82
  );

  static const SpringDescription pageTransitionSpring = SpringDescription(
    mass: 1.0,
    stiffness: 380.0,
    damping: 39.0, // ~critical damping 38.99
  );

  /// Creates a physical critically-damped [SpringSimulation] from [start] to [end].
  static SpringSimulation createSimulation({
    SpringDescription description = sheetSpring,
    double start = 0.0,
    double end = 1.0,
    double velocity = 0.0,
  }) {
    return SpringSimulation(description, start, end, velocity);
  }

  /// Curve adapter backed by a critically damped [SpringSimulation].
  static const Curve criticallyDampedCurve = _CriticallyDampedCurve(sheetSpring);
  static const Curve toolbarCurve = _CriticallyDampedCurve(toolbarSpring);
}

class _CriticallyDampedCurve extends Curve {
  const _CriticallyDampedCurve(this.description);

  final SpringDescription description;

  @override
  double transformInternal(double t) {
    final SpringSimulation sim = SpringSimulation(description, 0.0, 1.0, 0.0);
    // Map normalized [0, 1] duration onto 0.45s settling window.
    return sim.x(t * 0.45).clamp(0.0, 1.0);
  }
}
