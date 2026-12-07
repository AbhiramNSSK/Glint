import 'package:material_ui/material_ui.dart';

/// Dual-theme palette tokens matching Spec Section 2.1:
/// - Light Theme ("Frosted Quartz")
/// - Dark Theme ("Obsidian Prism")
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
  final List<Color> specularColors;

  /// "Frosted Quartz" light theme tokens.
  static const DocSuiteTokens frostedQuartz = DocSuiteTokens(
    isDark: false,
    canvasBase: Color(0xFFF4F7FB),
    glassTint: Color.fromRGBO(255, 255, 255, 0.68),
    glassTintDense: Color.fromRGBO(255, 255, 255, 0.84),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    hairlineBorder: Color.fromRGBO(15, 23, 42, 0.10),
    accentPrimary: Color(0xFF0284C7),
    accentSecondary: Color(0xFF7C3AED),
    specularColors: <Color>[
      Color.fromRGBO(255, 255, 255, 0.92),
      Color.fromRGBO(165, 243, 252, 0.65),
      Color.fromRGBO(221, 214, 254, 0.55),
      Color.fromRGBO(254, 215, 170, 0.45),
      Color.fromRGBO(255, 255, 255, 0.92),
    ],
  );

  /// "Obsidian Prism" dark theme tokens.
  static const DocSuiteTokens obsidianPrism = DocSuiteTokens(
    isDark: true,
    canvasBase: Color(0xFF090A0F),
    glassTint: Color.fromRGBO(22, 25, 38, 0.65),
    glassTintDense: Color.fromRGBO(22, 25, 38, 0.84),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    hairlineBorder: Color.fromRGBO(248, 250, 252, 0.14),
    accentPrimary: Color(0xFF38BDF8),
    accentSecondary: Color(0xFFE879F9),
    specularColors: <Color>[
      Color.fromRGBO(129, 140, 248, 0.85),
      Color.fromRGBO(232, 121, 249, 0.78),
      Color.fromRGBO(45, 212, 191, 0.82),
      Color.fromRGBO(255, 255, 255, 0.35),
      Color.fromRGBO(129, 140, 248, 0.85),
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
        brightness: brightness,
        surface: tokens.canvasBase,
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleMedium: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w600,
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
      specularColors: t < 0.5 ? specularColors : other.specularColors,
    );
  }
}
