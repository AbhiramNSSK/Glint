import 'dart:convert';


import 'os_integration_models.dart';


/// Module 10: OS Home Screen Widgets (WidgetKit / AppWidget), Quick Actions,
/// and Share Sheet / "Open With" Intent Router.
class OsIntegrationService {
  OsIntegrationService();


  static const List<QuickActionShortcut> defaultShortcuts = <QuickActionShortcut>[
    QuickActionShortcut(
      id: 'shortcut_scan',
      title: 'Scan Document',
      subtitle: 'Zero-copy camera capture',
      targetRoute: '/scanner',
      iconName: 'document_scanner',
    ),
    QuickActionShortcut(
      id: 'shortcut_viewer',
      title: 'Open Recent PDF',
      subtitle: '120Hz tile-pyramid viewer',
      targetRoute: '/viewer',
      iconName: 'menu_book',
    ),
    QuickActionShortcut(
      id: 'shortcut_tools',
      title: 'Compress & Redact',
      subtitle: 'Offline PDF studio',
      targetRoute: '/tools',
      iconName: 'tune',
    ),
  ];


  /// Builds a compact JSON snapshot (< 4 KB) for iOS WidgetKit AppGroup or
  /// Android AppWidget SharedPreferences storage.
  String buildWidgetSnapshotJson({
    required HomeWidgetKind kind,
    required List<WidgetDocumentEntry> recentDocs,
    DateTime? nowUtc,
  }) {
    final snapshot = HomeWidgetSnapshot(
      kind: kind,
      generatedAtIso8601: (nowUtc ?? DateTime.now().toUtc()).toIso8601String(),
      recentEntries: recentDocs.take(4).toList(growable: false),
      shortcuts: defaultShortcuts,
    );
    return jsonEncode(snapshot.toJson());
  }


  /// Resolves an incoming OS Share Sheet or "Open With" intent into the
  /// corresponding GoRouter destination path.
  String resolveShareIntentRoute(IncomingSharePayload payload) {
    final mime = payload.mimeType.toLowerCase();
    final action = payload.suggestedAction.toLowerCase();


    if (action == 'scan' || mime.startsWith('image/')) {
      return '/scanner';
    }
    if (action == 'compress' || action == 'redact' || action == 'convert') {
      return '/tools';
    }
    if (mime == 'application/pdf' ||
        mime.contains('officedocument') ||
        mime == 'text/markdown' ||
        mime == 'text/html') {
      return '/viewer';
    }
    return '/workspace';
  }
}