import 'package:material_ui/material_ui.dart';


/// Home screen widget layouts for iOS WidgetKit & Android AppWidgetProvider.
enum HomeWidgetKind { quickScan, recentDocuments, smartCompress }


/// OS Home Screen Quick Action shortcut descriptor.
@immutable
class QuickActionShortcut {
  const QuickActionShortcut({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.targetRoute,
    required this.iconName,
  });


  final String id;
  final String title;
  final String subtitle;
  final String targetRoute;
  final String iconName;


  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'targetRoute': targetRoute,
        'iconName': iconName,
      };
}


/// Compact document item serialized into iOS AppGroup / Android SharedPreferences.
@immutable
class WidgetDocumentEntry {
  const WidgetDocumentEntry({
    required this.documentId,
    required this.title,
    required this.pageCount,
    required this.formatLabel,
    required this.updatedIso8601,
  });


  final String documentId;
  final String title;
  final int pageCount;
  final String formatLabel;
  final String updatedIso8601;


  Map<String, Object?> toJson() => <String, Object?>{
        'documentId': documentId,
        'title': title,
        'pageCount': pageCount,
        'formatLabel': formatLabel,
        'updatedIso8601': updatedIso8601,
      };
}


/// Serializable snapshot consumed by native iOS WidgetKit / Android AppWidget.
@immutable
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.kind,
    required this.generatedAtIso8601,
    required this.recentEntries,
    required this.shortcuts,
  });


  final HomeWidgetKind kind;
  final String generatedAtIso8601;
  final List<WidgetDocumentEntry> recentEntries;
  final List<QuickActionShortcut> shortcuts;


  Map<String, Object?> toJson() => <String, Object?>{
        'kind': kind.name,
        'generatedAt': generatedAtIso8601,
        'recentEntries': recentEntries.map((e) => e.toJson()).toList(),
        'shortcuts': shortcuts.map((s) => s.toJson()).toList(),
      };
}


/// Incoming OS Share Sheet / "Open With" payload.
@immutable
class IncomingSharePayload {
  const IncomingSharePayload({
    required this.uri,
    required this.mimeType,
    this.suggestedAction = 'view',
  });


  final String uri;
  final String mimeType;
  final String suggestedAction;
}