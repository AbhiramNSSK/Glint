import 'package:material_ui/material_ui.dart';

/// Unified Glint design tokens matching Glint Desktop & hemvar.pages.dev:
/// - Light Theme ("Frosted Parchment" — #FAF8F3, #111625, #2563EB, #D97706)
/// - Dark Theme  ("Obsidian Dark"    — #0B0E14, #F3F0E8, #3B82F6, #F59E0B)
@immutable
class DocSuiteTokens extends ThemeExtension<DocSuiteTokens> {
  const DocSuiteTokens({
    required this.isDark,
    required this.canvasBase,
    required this.glassTint,
    required this.glassTintDense,
    required this.textPrimary,
    required this.textSecondary,
    required this.hairlineBorder,
    required this.accentPrimary,
    required this.accentSecondary,
    required this.accentTeal,
    required this.accentEmerald,
    required this.accentDanger,
    required this.amberSoft,
    required this.specularColors,
  });

  final bool isDark;
  final Color canvasBase;
  final Color glassTint;
  final Color glassTintDense;
  final Color textPrimary;
  final Color textSecondary;
  final Color hairlineBorder;
  final Color accentPrimary;
  final Color accentSecondary;
  final Color accentTeal;
  final Color accentEmerald;
  final Color accentDanger;
  final Color amberSoft;
  final List<Color> specularColors;

  /// "Frosted Parchment" light theme (exact Glint Desktop match).
  static const DocSuiteTokens frostedQuartz = DocSuiteTokens(
    isDark: false,
    canvasBase: Color(0xFFFAF8F3),
    glassTint: Color.fromRGBO(255, 255, 255, 0.86),
    glassTintDense: Color.fromRGBO(255, 255, 255, 0.94),
    textPrimary: Color(0xFF111625),
    textSecondary: Color(0xFF475569),
    hairlineBorder: Color.fromRGBO(17, 22, 37, 0.10),
    accentPrimary: Color(0xFF2563EB),
    accentSecondary: Color(0xFFD97706),
    accentTeal: Color(0xFF0D9488),
    accentEmerald: Color(0xFF059669),
    accentDanger: Color(0xFFDC2626),
    amberSoft: Color(0xFFFEF3C7),
    specularColors: <Color>[
      Color.fromRGBO(255, 255, 255, 0.94),
      Color.fromRGBO(254, 243, 199, 0.72),
      Color.fromRGBO(219, 234, 254, 0.62),
      Color.fromRGBO(204, 251, 241, 0.48),
      Color.fromRGBO(255, 255, 255, 0.94),
    ],
  );

  /// "Obsidian Dark" theme (exact Glint Desktop match).
  static const DocSuiteTokens obsidianPrism = DocSuiteTokens(
    isDark: true,
    canvasBase: Color(0xFF0B0E14),
    glassTint: Color.fromRGBO(19, 24, 36, 0.84),
    glassTintDense: Color.fromRGBO(21, 27, 40, 0.94),
    textPrimary: Color(0xFFF3F0E8),
    textSecondary: Color(0xFF94A3B8),
    hairlineBorder: Color.fromRGBO(248, 250, 252, 0.10),
    accentPrimary: Color(0xFF3B82F6),
    accentSecondary: Color(0xFFF59E0B),
    accentTeal: Color(0xFF14B8A6),
    accentEmerald: Color(0xFF10B981),
    accentDanger: Color(0xFFEF4444),
    amberSoft: Color.fromRGBO(217, 119, 6, 0.18),
    specularColors: <Color>[
      Color.fromRGBO(245, 158, 11, 0.55),
      Color.fromRGBO(59, 130, 246, 0.65),
      Color.fromRGBO(20, 184, 166, 0.55),
      Color.fromRGBO(255, 255, 255, 0.28),
      Color.fromRGBO(245, 158, 11, 0.55),
    ],
  );

  static DocSuiteTokens of(BuildContext context) {
    return Theme.of(context).extension<DocSuiteTokens>() ?? frostedQuartz;
  }

  static ThemeData buildThemeData(bool dark) {
    final DocSuiteTokens tokens = dark ? obsidianPrism : frostedQuartz;
    final Brightness brightness = dark ? Brightness.dark : Brightness.light;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: tokens.canvasBase,
      colorScheme: ColorScheme.fromSeed(
        seedColor: tokens.accentPrimary,
        secondary: tokens.accentSecondary,
        brightness: brightness,
        surface: tokens.canvasBase,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        headlineSmall: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        titleMedium: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: TextStyle(color: tokens.textPrimary),
        bodySmall: TextStyle(color: tokens.textSecondary),
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
  }

  @override
  DocSuiteTokens copyWith({
    bool? isDark,
    Color? canvasBase,
    Color? glassTint,
    Color? glassTintDense,
    Color? textPrimary,
    Color? textSecondary,
    Color? hairlineBorder,
    Color? accentPrimary,
    Color? accentSecondary,
    Color? accentTeal,
    Color? accentEmerald,
    Color? accentDanger,
    Color? amberSoft,
    List<Color>? specularColors,
  }) {
    return DocSuiteTokens(
      isDark: isDark ?? this.isDark,
      canvasBase: canvasBase ?? this.canvasBase,
      glassTint: glassTint ?? this.glassTint,
      glassTintDense: glassTintDense ?? this.glassTintDense,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      hairlineBorder: hairlineBorder ?? this.hairlineBorder,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      accentTeal: accentTeal ?? this.accentTeal,
      accentEmerald: accentEmerald ?? this.accentEmerald,
      accentDanger: accentDanger ?? this.accentDanger,
      amberSoft: amberSoft ?? this.amberSoft,
      specularColors: specularColors ?? this.specularColors,
    );
  }

  @override
  DocSuiteTokens lerp(ThemeExtension<DocSuiteTokens>? other, double t) {
    if (other is! DocSuiteTokens) return this;
    return DocSuiteTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvasBase: Color.lerp(canvasBase, other.canvasBase, t)!,
      glassTint: Color.lerp(glassTint, other.glassTint, t)!,
      glassTintDense: Color.lerp(glassTintDense, other.glassTintDense, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      hairlineBorder: Color.lerp(hairlineBorder, other.hairlineBorder, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      accentTeal: Color.lerp(accentTeal, other.accentTeal, t)!,
      accentEmerald: Color.lerp(accentEmerald, other.accentEmerald, t)!,
      accentDanger: Color.lerp(accentDanger, other.accentDanger, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      specularColors: t < 0.5 ? specularColors : other.specularColors,
    );
  }
}
