import 'package:material_ui/material_ui.dart';


/// Supported workspace session modes (local-only is first-class and default).
enum WorkspaceProviderKind { localOnly, google, apple }


/// Workspace lock state.
enum DeviceLockState { unlocked, locked, hardwareUnavailable }


/// Immutable workspace session descriptor.
@immutable
class WorkspaceSession {
  const WorkspaceSession({
    required this.accountId,
    required this.displayName,
    required this.provider,
    required this.startedAt,
    this.isZeroKnowledgeLocal = true,
  });


  final String accountId;
  final String displayName;
  final WorkspaceProviderKind provider;
  final DateTime startedAt;
  final bool isZeroKnowledgeLocal;


  factory WorkspaceSession.localGuest() => WorkspaceSession(
        accountId: 'local_workspace_user',
        displayName: 'Local Workspace (Offline)',
        provider: WorkspaceProviderKind.localOnly,
        startedAt: DateTime.now(),
        isZeroKnowledgeLocal: true,
      );
}


/// Workspace idle lock policy.
@immutable
class WorkspaceLockPolicy {
  const WorkspaceLockPolicy({
    this.requireDeviceLockOnResume = true,
    this.autoLockTimeoutSeconds = 120,
    this.allowOfflineLocalOnly = true,
    this.wipeTransientCacheOnLock = true,
  });


  final bool requireDeviceLockOnResume;
  final int autoLockTimeoutSeconds;
  final bool allowOfflineLocalOnly;
  final bool wipeTransientCacheOnLock;


  WorkspaceLockPolicy copyWith({
    bool? requireDeviceLockOnResume,
    int? autoLockTimeoutSeconds,
    bool? allowOfflineLocalOnly,
    bool? wipeTransientCacheOnLock,
  }) {
    return WorkspaceLockPolicy(
      requireDeviceLockOnResume:
          requireDeviceLockOnResume ?? this.requireDeviceLockOnResume,
      autoLockTimeoutSeconds:
          autoLockTimeoutSeconds ?? this.autoLockTimeoutSeconds,
      allowOfflineLocalOnly:
          allowOfflineLocalOnly ?? this.allowOfflineLocalOnly,
      wipeTransientCacheOnLock:
          wipeTransientCacheOnLock ?? this.wipeTransientCacheOnLock,
    );
  }
}