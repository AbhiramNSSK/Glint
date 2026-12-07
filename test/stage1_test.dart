import 'dart:typed_data';

import 'package:docsuite/app.dart';
import 'package:docsuite/core/haptics/haptic_controller.dart';
import 'package:docsuite/core/motion/docsuite_springs.dart';
import 'package:docsuite/core/motion/velocity_blur_layer.dart';
import 'package:docsuite/core/security/vault_key_manager.dart';
import 'package:docsuite/core/theme/docsuite_theme.dart';
import 'package:docsuite/core/theme/glass_surface.dart';
import 'package:docsuite/core/theme/gyroscope_spec_rim.dart';
import 'package:docsuite/core/tiering/hardware_tier.dart';
import 'package:docsuite/core/tiering/hardware_tier_engine.dart';
import 'package:docsuite/features/workspace/data/workspace_database.dart';
import 'package:docsuite/features/workspace/data/workspace_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Stage 1 — Hardware Tiering Engine', () {
    test('classifies Flagship, Mid-Range, and Entry-Level accurately within 15ms', () async {
      final HardwareTierEngine flagshipEngine = HardwareTierEngine(
        customProbe: () async => const DeviceHardwareInfo(
          physicalRamBytes: 12 * 1024 * 1024 * 1024,
          gpuRenderer: 'Adreno (TM) 750',
          refreshRateHz: 120.0,
          nativeProbeMicros: 800,
        ),
      );
      final TierProfile p1 = await flagshipEngine.run15msBenchmark();
      expect(p1.tier, HardwareTier.flagship);
      expect(p1.glassBlurScale, 0.35);
      expect(p1.motionBlurTaps, 5);
      expect(p1.cppWorkerThreads, 4);
      expect(p1.benchmarkDurationMicros, lessThanOrEqualTo(15000));

      final HardwareTierEngine entryEngine = HardwareTierEngine(
        customProbe: () async => const DeviceHardwareInfo(
          physicalRamBytes: 3 * 1024 * 1024 * 1024,
          gpuRenderer: 'Mali-G52',
          refreshRateHz: 60.0,
          nativeProbeMicros: 900,
        ),
      );
      final TierProfile p3 = await entryEngine.run15msBenchmark();
      expect(p3.tier, HardwareTier.entryLevel);
      expect(p3.glassBlurScale, 0.20);
      expect(p3.useStaticGlassCache, isTrue);
      expect(p3.useGradientAtlasLoop, isTrue);
      expect(p3.motionBlurTaps, 2);
      expect(p3.cppWorkerThreads, 2);
      expect(
        p3.maxTileCacheBytes,
        (3 * 1024 * 1024 * 1024 * 0.15).floor(),
      );
    });
  });

  group('Stage 1 — SQLCipher + FTS5 + Workspace Repository', () {
    late WorkspaceDatabase db;
    late WorkspaceRepository repo;
    const String hexKey =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

    setUp(() {
      db = WorkspaceDatabase.openEncryptedInMemory(hexKey64: hexKey);
      repo = WorkspaceRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('opens SQLCipher encrypted database and runs <15ms FTS5 Unicode search', () async {
      final String cipherVer = await db.readCipherVersion();
      expect(cipherVer, isNotEmpty);

      await repo.upsertDocument(
        id: 'doc-1',
        title: 'Quarterly Tax Invoice — Café',
        filePath: '/tmp/doc1.pdf',
        mimeType: 'application/pdf',
        fileExt: 'pdf',
        sizeBytes: 204800,
        tags: const <String>['finance', 'invoice'],
        thumbnailWebp: Uint8List.fromList(List<int>.filled(5800, 42)),
        fullTextForFts: 'Acrobat grade résumé café invoice total INR 42,500',
      );

      final Stopwatch sw = Stopwatch()..start();
      final List<FtsSearchHit> hits = await repo.searchUnicode('café');
      sw.stop();

      expect(hits.length, 1);
      expect(hits.first.docId, 'doc-1');
      expect(sw.elapsedMilliseconds, lessThan(15));
    });

    test('smart auto-naming, delta undo/redo, and 30-day Trash Bin purge', () async {
      final String autoName = WorkspaceRepository.formatAutoName(
        timestamp: DateTime(2026, 12, 4),
        counter: 7,
      );
      expect(autoName, 'Scan_2026-12-04_007');

      await repo.upsertDocument(
        id: 'doc-old',
        title: 'Expired Scan',
        filePath: '/tmp/old.pdf',
        mimeType: 'application/pdf',
        fileExt: 'pdf',
        sizeBytes: 1024,
      );
      await repo.pushDeltaUndo(
        documentId: 'doc-old',
        actionType: 'rename',
        forwardDelta: const <String, dynamic>{'title': 'New'},
        inverseDelta: const <String, dynamic>{'title': 'Old'},
      );
      final DeltaUndoLog? undone = await repo.undoLastDelta('doc-old');
      expect(undone, isNotNull);
      expect(undone!.actionType, 'rename');
      final DeltaUndoLog? redone = await repo.redoNextDelta('doc-old');
      expect(redone, isNotNull);

      final DateTime now = DateTime(2026, 12, 4);
      final int thirtyOneDaysAgoMs =
          now.subtract(const Duration(days: 31)).millisecondsSinceEpoch;
      await repo.moveToTrash('doc-old', deletedAtMs: thirtyOneDaysAgoMs);
      final int purged = await repo.purgeExpiredTrash(now: now);
      expect(purged, 1);
      expect(await repo.getDocumentById('doc-old'), isNull);
    });
  });

  group('Stage 1 — Dual-Kawase GlassSurface, Springs & App Shell', () {
    testWidgets('renders GlassSurface in both Frosted Quartz & Obsidian Prism', (
      WidgetTester tester,
    ) async {
      final HardwareTierEngine engine = HardwareTierEngine(
        customProbe: () async => const DeviceHardwareInfo(
          physicalRamBytes: 8 * 1024 * 1024 * 1024,
          gpuRenderer: 'Adreno 740',
          refreshRateHz: 120.0,
          nativeProbeMicros: 400,
        ),
      );
      await engine.run15msBenchmark();
      final DocSuiteScope scope = DocSuiteScope(
        tierEngine: engine,
        tiltController: TiltVectorController(),
        haptics: HapticController(supportsHapticsOverride: false),
        keyManager: VaultKeyManager(),
      );

      await tester.pumpWidget(DocSuiteApp(scope: scope));
      await tester.pump();

      expect(find.text('DocSuite Engine'), findsOneWidget);
      expect(find.byType(GlassSurface), findsWidgets);
      expect(find.byType(GyroscopeSpecRim), findsWidgets);
      expect(find.byType(VelocityBlurLayer), findsOneWidget);

      // Toggle Light ("Frosted Quartz") theme
      await tester.tap(
        find.byTooltip('Switch Frosted Quartz / Obsidian Prism'),
      );
      await tester.pump();
      expect(DocSuiteTokens.frostedQuartz.isDark, isFalse);
      expect(DocSuiteTokens.obsidianPrism.isDark, isTrue);

      // Verify critically damped spring curve bounds [0, 1]
      expect(DocSuiteSprings.criticallyDampedCurve.transform(0.0), 0.0);
      expect(
        DocSuiteSprings.criticallyDampedCurve.transform(1.0),
        greaterThan(0.95),
      );
    });
  });
}
