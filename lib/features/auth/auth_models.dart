import 'package:material_ui/material_ui.dart';


/// Supported authentication modes (local-only is first-class and default).
enum AuthProviderKind { localOnly, google, apple }


/// Biometric vault lock state.
enum BiometricLockState { unlocked, locked, hardwareUnavailable }


/// Immutable authenticated user session.
@immutable
class AuthSession {
  const AuthSession({
    required this.accountId,
    required this.displayName,
    required this.provider,
    required this.signedInAt,
    this.isZeroKnowledgeLocal = true,
  });


  final String accountId;
  final String displayName;
  final AuthProviderKind provider;
  final DateTime signedInAt;
  final bool isZeroKnowledgeLocal;


  factory AuthSession.localGuest() => AuthSession(
        accountId: 'local_vault_user',
        displayName: 'Local Vault (Offline)',
        provider: AuthProviderKind.localOnly,
        signedInAt: DateTime.now(),
        isZeroKnowledgeLocal: true,
      );
}


/// Vault lock and idle timeout policy.
@immutable
class VaultLockPolicy {
  const VaultLockPolicy({
    this.requireBiometricsOnResume = true,
    this.autoLockTimeoutSeconds = 120,
    this.allowOfflineLocalOnly = true,
    this.wipeTransientCacheOnLock = true,
  });


  final bool requireBiometricsOnResume;
  final int autoLockTimeoutSeconds;
  final bool allowOfflineLocalOnly;
  final bool wipeTransientCacheOnLock;


  VaultLockPolicy copyWith({
    bool? requireBiometricsOnResume,
    int? autoLockTimeoutSeconds,
    bool? allowOfflineLocalOnly,
    bool? wipeTransientCacheOnLock,
  }) {
    return VaultLockPolicy(
      requireBiometricsOnResume:
          requireBiometricsOnResume ?? this.requireBiometricsOnResume,
      autoLockTimeoutSeconds:
          autoLockTimeoutSeconds ?? this.autoLockTimeoutSeconds,
      allowOfflineLocalOnly:
          allowOfflineLocalOnly ?? this.allowOfflineLocalOnly,
      wipeTransientCacheOnLock:
          wipeTransientCacheOnLock ?? this.wipeTransientCacheOnLock,
    );
  }
}