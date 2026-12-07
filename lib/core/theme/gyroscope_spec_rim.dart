import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'docsuite_theme.dart';

/// Broadcasts smoothed pitch/roll tilt angles from device accelerometer /
/// gyroscope so all visible [GyroscopeSpecRim] surfaces shift specular highlights
/// synchronously without opening duplicate sensor streams.
class TiltVectorController extends ChangeNotifier {
  TiltVectorController();

  StreamSubscription<AccelerometerEvent>? _accelSub;
  double _angleRadians = math.pi * 0.25;
  double _pitch = 0.0;
  double _roll = 0.0;
  bool _running = false;

  double get angleRadians => _angleRadians;
  double get pitch => _pitch;
  double get roll => _roll;

  void start() {
    if (_running) return;
    _running = true;
    try {
      _accelSub = accelerometerEventStream(
        samplingPeriod: const Duration(milliseconds: 33),
      ).listen(
        (AccelerometerEvent e) {
          final double nextPitch = math.atan2(e.y, math.max(0.1, e.z.abs()));
          final double nextRoll = math.atan2(e.x, math.max(0.1, e.z.abs()));
          final double nextAngle = math.atan2(nextPitch, nextRoll);
          // Deadband avoids waking GPU when device sits still on a table.
          if ((nextAngle - _angleRadians).abs() > 0.02 ||
              (nextPitch - _pitch).abs() > 0.015 ||
              (nextRoll - _roll).abs() > 0.015) {
            _pitch = _pitch * 0.7 + nextPitch * 0.3;
            _roll = _roll * 0.7 + nextRoll * 0.3;
            _angleRadians = math.atan2(_pitch, _roll);
            notifyListeners();
          }
        },
        onError: (_) {
          // Safe no-op on emulators or devices without accelerometer.
        },
      );
    } catch (_) {
      // Headless unit test safe no-op.
    }
  }

  void setSyntheticTilt({required double pitch, required double roll}) {
    _pitch = pitch;
    _roll = roll;
    _angleRadians = math.atan2(pitch, roll);
    notifyListeners();
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    super.dispose();
  }
}

/// 1px `CustomPainter` border driven by device pitch/roll vectors, shifting a
/// `SweepGradient` specular highlight along glass rims as the device tilts.
class GyroscopeSpecRim extends StatelessWidget {
  const GyroscopeSpecRim({
    super.key,
    required this.borderRadius,
    this.tiltController,
    this.strokeWidth = 1.0,
    required this.child,
  });

  final BorderRadius borderRadius;
  final TiltVectorController? tiltController;
  final double strokeWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final DocSuiteTokens tokens = DocSuiteTokens.of(context);
    if (tiltController == null) {
      return CustomPaint(
        foregroundPainter: _SpecRimPainter(
          borderRadius: borderRadius,
          strokeWidth: strokeWidth,
          angleRadians: math.pi * 0.25,
          colors: tokens.specularColors,
        ),
        child: child,
      );
    }
    return ListenableBuilder(
      listenable: tiltController!,
      builder: (BuildContext context, Widget? child) {
        return CustomPaint(
          foregroundPainter: _SpecRimPainter(
            borderRadius: borderRadius,
            strokeWidth: strokeWidth,
            angleRadians: tiltController!.angleRadians,
            colors: tokens.specularColors,
          ),
          child: child,
        );
      },
      child: child,
    );
  }
}

class _SpecRimPainter extends CustomPainter {
  _SpecRimPainter({
    required this.borderRadius,
    required this.strokeWidth,
    required this.angleRadians,
    required this.colors,
  });

  final BorderRadius borderRadius;
  final double strokeWidth;
  final double angleRadians;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final RRect rrect = borderRadius.toRRect(Offset.zero & size).deflate(strokeWidth * 0.5);
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: 0.0,
        endAngle: math.pi * 2.0,
        colors: colors,
        stops: const <double>[0.0, 0.25, 0.5, 0.75, 1.0],
        transform: GradientRotation(angleRadians),
      ).createShader(Offset.zero & size);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecRimPainter oldDelegate) {
    return oldDelegate.angleRadians != angleRadians ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.colors != colors;
  }
}
