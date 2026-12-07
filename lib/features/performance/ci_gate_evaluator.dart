import 'package:material_ui/material_ui.dart';


/// Measured runtime & build telemetry fed into the Mandatory CI/CD Gate check.
@immutable
class CiPerformanceMetrics {
  const CiPerformanceMetrics({
    required this.refreshRateHz,
    required this.p99FrameTimeMs,
    required this.idleCpuPercentAt250ms,
    required this.idleGpuPercentAt250ms,
    required this.peakRssMbHeavySession,
    required this.thousandPagePdfRssMb,
    required this.releaseBinarySizeMb,
    required this.coldStartMs,
    required this.bundledAssetPaths,
  });


  final int refreshRateHz;
  final double p99FrameTimeMs;
  final double idleCpuPercentAt250ms;
  final double idleGpuPercentAt250ms;
  final double peakRssMbHeavySession;
  final double thousandPagePdfRssMb;
  final double releaseBinarySizeMb;
  final int coldStartMs;
  final List<String> bundledAssetPaths;
}


/// Outcome of a single CI/CD architectural gate.
@immutable
class CiGateCheck {
  const CiGateCheck({
    required this.name,
    required this.passed,
    required this.actual,
    required this.threshold,
  });


  final String name;
  final bool passed;
  final String actual;
  final String threshold;
}


/// Aggregate CI/CD gate report.
@immutable
class CiGateReport {
  const CiGateReport({required this.checks});


  final List<CiGateCheck> checks;


  bool get allPassed => checks.every((c) => c.passed);
  List<CiGateCheck> get failures =>
      checks.where((c) => !c.passed).toList(growable: false);
}


/// Evaluates all mandatory ADOBERIVAL architectural & CI/CD gates:
/// - p99 UI+raster frame time: < 8.0 ms (120Hz) / < 14.0 ms (60Hz)
/// - Idle power: 0.0% CPU & GPU within 250 ms of touch release
/// - Peak RSS RAM: < 220 MB (200p scanned PDF + 20 MB PPTX) & < 95 MB (1000p PDF)
/// - Release binary size: < 28.0 MB with ZERO OCR/ML model files
/// - Cold start: < 320 ms
class CiGateEvaluator {
  const CiGateEvaluator();


  static const List<String> forbiddenMlExtensions = <String>[
    '.tflite',
    '.onnx',
    '.mlmodel',
    '.mlmodelc',
    '.traineddata',
    '.pb',
    '.pt',
    'tessdata',
  ];


  CiGateReport evaluate(CiPerformanceMetrics m) {
    final frameLimitMs = m.refreshRateHz >= 120 ? 8.0 : 14.0;
    final mlMatches = findForbiddenMlAssets(m.bundledAssetPaths);


    return CiGateReport(
      checks: <CiGateCheck>[
        CiGateCheck(
          name: 'p99 Frame Time (${m.refreshRateHz}Hz)',
          passed: m.p99FrameTimeMs < frameLimitMs,
          actual: '${m.p99FrameTimeMs.toStringAsFixed(2)} ms',
          threshold: '< ${frameLimitMs.toStringAsFixed(1)} ms',
        ),
        CiGateCheck(
          name: 'Idle Power (250ms post-touch)',
          passed: m.idleCpuPercentAt250ms == 0.0 &&
              m.idleGpuPercentAt250ms == 0.0,
          actual:
              'CPU ${m.idleCpuPercentAt250ms.toStringAsFixed(1)}% / GPU ${m.idleGpuPercentAt250ms.toStringAsFixed(1)}%',
          threshold: '0.0% CPU / 0.0% GPU',
        ),
        CiGateCheck(
          name: 'Peak RSS (200p PDF + 20MB PPTX)',
          passed: m.peakRssMbHeavySession < 220.0,
          actual: '${m.peakRssMbHeavySession.toStringAsFixed(1)} MB',
          threshold: '< 220.0 MB',
        ),
        CiGateCheck(
          name: '1,000-Page PDF LRU Ceiling',
          passed: m.thousandPagePdfRssMb < 95.0,
          actual: '${m.thousandPagePdfRssMb.toStringAsFixed(1)} MB',
          threshold: '< 95.0 MB',
        ),
        CiGateCheck(
          name: 'Release Binary Size',
          passed: m.releaseBinarySizeMb < 28.0,
          actual: '${m.releaseBinarySizeMb.toStringAsFixed(2)} MB',
          threshold: '< 28.0 MB',
        ),
        CiGateCheck(
          name: 'Zero OCR / ML Models',
          passed: mlMatches.isEmpty,
          actual: mlMatches.isEmpty
              ? '0 forbidden artifacts'
              : 'Found: ${mlMatches.join(', ')}',
          threshold: '0 forbidden artifacts',
        ),
        CiGateCheck(
          name: 'Cold Start Latency',
          passed: m.coldStartMs < 320,
          actual: '${m.coldStartMs} ms',
          threshold: '< 320 ms',
        ),
      ],
    );
  }


  List<String> findForbiddenMlAssets(List<String> assetPaths) {
    final flagged = <String>[];
    for (final path in assetPaths) {
      final lower = path.toLowerCase();
      for (final ext in forbiddenMlExtensions) {
        if (lower.contains(ext)) {
          flagged.add(path);
          break;
        }
      }
    }
    return flagged;
  }
}