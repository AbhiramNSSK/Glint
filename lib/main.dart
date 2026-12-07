import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/haptics/haptic_controller.dart';
import 'core/security/vault_key_manager.dart';
import 'core/theme/gyroscope_spec_rim.dart';
import 'core/tiering/hardware_tier_engine.dart';
import 'features/workspace/data/workspace_database.dart';
import 'features/workspace/data/workspace_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final HardwareTierEngine tierEngine = HardwareTierEngine();
  final TiltVectorController tiltController = TiltVectorController();
  final VaultKeyManager keyManager = VaultKeyManager();

  // Execute <=15ms hardware tiering benchmark on startup; defer heavy DB/FFI
  // initialization asynchronously to preserve sub-320ms cold start.
  await tierEngine.initialize();

  final DocSuiteScope scope = DocSuiteScope(
    tierEngine: tierEngine,
    tiltController: tiltController,
    haptics: HapticController.instance,
    keyManager: keyManager,
  );

  runApp(DocSuiteApp(scope: scope));

  unawaited(_warmEncryptedVault(scope));
}

Future<void> _warmEncryptedVault(DocSuiteScope scope) async {
  try {
    final String hexKey = await scope.keyManager.getOrCreateDatabaseHexKey();
    final WorkspaceDatabase db =
        await WorkspaceDatabase.openEncrypted(hexKey64: hexKey);
    scope.database = db;
    scope.repository = WorkspaceRepository(db);
  } catch (err) {
    debugPrint('Vault initialization deferred error: $err');
  }
}
