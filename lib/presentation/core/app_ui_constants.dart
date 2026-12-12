import 'package:material_ui/material_ui.dart';

/// Design tokens for PG Sathi.
///
/// One brand hue (indigo) on a cool, slightly tinted canvas, with white
/// surfaces, hairline borders and soft, low-contrast shadows. Every screen
/// should pull colour, type, spacing and radius from here so the app reads as
/// a single system.
abstract class AppUIConstants {
  // =========================================================================
  // BRAND
  // =========================================================================

  /// Primary brand colour - deep indigo. Buttons, selected states, links.
  static const Color primary = Color(0xFF3730A3);

  /// Brighter indigo for icons, active nav items and highlights on white.
  static const Color primaryLight = Color(0xFF4F46E5);

  /// Secondary text accent - cool slate.
  static const Color secondary = Color(0xFF64748B);

  /// Accent - lighter indigo, used for secondary call-to-actions.
  static const Color accent = Color(0xFF6366F1);

  /// Pale indigo tint for selected states and icon wells.
  static const Color primarySoft = Color(0xFFEEF2FF);

  /// Slightly stronger indigo tint for accent highlights.
  static const Color accentSoft = Color(0xFFE0E7FF);

  // =========================================================================
  // STATUS
  // =========================================================================

  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFE11D48);

  /// Pending owner approval - violet.
  static const Color approval = Color(0xFF7C3AED);

  /// Premium subscriber highlight - gold.
  static const Color premiumGold = Color(0xFFF5B301);

  /// Skeleton loading placeholders (base, shimmer highlight).
  static const Color skeletonBase = Color(0xFFEDEFF6);
  static const Color skeletonHighlight = Color(0xFFF7F8FC);

  // =========================================================================
  // SURFACES & TEXT
  // =========================================================================

  /// Screen canvas - a barely-there cool grey so white cards lift off it.
  static const Color background = Color(0xFFF5F6FA);

  /// Card and sheet surface.
  static const Color surface = Color(0xFFFFFFFF);

  /// Muted fill for inset fields, chips and icon wells.
  static const Color surfaceMuted = Color(0xFFF0F2F8);

  /// Hairline border.
  static const Color border = Color(0xFFE5E8F0);

  /// Divider between list rows.
  static const Color divider = Color(0xFFEEF0F6);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF5B6478);
  static const Color textTertiary = Color(0xFF9AA3B5);
  static const Color disabled = Color(0xFFCDD3DF);

  /// Header band colors (white, matching the light theme).
  static const List<Color> heroColors = [surface, surface];

  // =========================================================================
  // CHARTS
  // =========================================================================

  static const Color chartPrimary = Color(0xFF4F46E5);
  static const Color chartAccent = accent;
  static const Color chartGrid = Color(0xFFEEF0F6);
  static const Color chartTooltip = Color(0xFF0F172A);

  // =========================================================================
  // SPACING (4-pt grid)
  // =========================================================================

  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 12.0;
  static const double spacingLg = 16.0;
  static const double spacingXl = 20.0;
  static const double spacing2Xl = 24.0;
  static const double spacing3Xl = 32.0;

  // =========================================================================
  // RADIUS
  // =========================================================================

  static const double radiusSm = 10.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 18.0;
  static const double radiusXl = 22.0;
  static const double radiusFull = 100.0;

  // =========================================================================
  // ELEVATION - soft, low-contrast, mostly tinted with the brand
  // =========================================================================

  static BoxShadow get shadowSm => BoxShadow(
    color: const Color(0xFF1E1B4B).withValues(alpha: 0.05),
    blurRadius: 10,
    offset: const Offset(0, 2),
  );

  static BoxShadow get shadowMd => BoxShadow(
    color: const Color(0xFF1E1B4B).withValues(alpha: 0.07),
    blurRadius: 18,
    offset: const Offset(0, 6),
  );

  static BoxShadow get shadowLg => BoxShadow(
    color: const Color(0xFF1E1B4B).withValues(alpha: 0.10),
    blurRadius: 28,
    offset: const Offset(0, 10),
  );

  // =========================================================================
  // CARD DECORATION
  // =========================================================================

  static BoxDecoration get cardDecoration => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(radiusLg),
    boxShadow: [shadowSm],
  );

  static BoxDecoration get cardDecorationFlat => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(radiusLg),
    border: Border.all(color: border),
  );

  // =========================================================================
  // TYPE SCALE
  // =========================================================================

  static const TextStyle headingLg = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.6,
    height: 1.2,
  );

  static const TextStyle headingMd = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.3,
    height: 1.25,
  );

  static const TextStyle headingSm = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.2,
  );

  static const TextStyle bodyLg = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    height: 1.4,
  );

  static const TextStyle bodyMd = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: textSecondary,
    height: 1.45,
  );

  static const TextStyle bodySm = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: textSecondary,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: textTertiary,
    letterSpacing: 0.2,
  );

  static const TextStyle labelMd = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    color: textSecondary,
  );

  static const TextStyle statValue = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: textPrimary,
    letterSpacing: -0.8,
    height: 1.1,
  );

  // =========================================================================
  // BUTTONS
  // =========================================================================

  static ButtonStyle get primaryButtonStyle => ElevatedButton.styleFrom(
    backgroundColor: primary,
    foregroundColor: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMd),
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: spacingXl,
      vertical: 14,
    ),
    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
  );

  static ButtonStyle get secondaryButtonStyle => OutlinedButton.styleFrom(
    foregroundColor: primary,
    side: const BorderSide(color: border),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMd),
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: spacingXl,
      vertical: 14,
    ),
    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
  );

  /// Accent call-to-action button.
  static ButtonStyle get accentButtonStyle => ElevatedButton.styleFrom(
    backgroundColor: accent,
    foregroundColor: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMd),
    ),
    padding: const EdgeInsets.symmetric(horizontal: spacingXl, vertical: 14),
    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
  );

  // =========================================================================
  // STATUS MAPPING
  // =========================================================================

  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
      case 'complete':
      case 'paid':
      case 'occupied':
      case 'checked_out':
        return success;
      case 'pending':
      case 'due':
      case 'notice':
      case 'checked_in':
        return warning;
      case 'vacant':
        return accent;
      case 'expired':
      case 'overdue':
      case 'error':
        return error;
      default:
        return textSecondary;
    }
  }

  static Color getStatusBackgroundColor(String status) =>
      getStatusColor(status).withValues(alpha: 0.1);
}
