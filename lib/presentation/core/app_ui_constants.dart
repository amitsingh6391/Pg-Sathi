import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'app_ui_constants.dart';

/// Design tokens for PG Sathi.
///
/// One brand hue (indigo) on a cool, faintly tinted canvas. White surfaces,
/// hairline borders, and ink-coloured text with Inter for everything, so the
/// app reads as a single product. Every screen should pull colour, type,
/// spacing and radius from here.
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

  /// Signature gradient for hero surfaces and primary emphasis. Subtle, never
  /// used for body text or large data areas.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF312E81), Color(0xFF4F46E5)],
  );

  // =========================================================================
  // STATUS
  // =========================================================================

  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFD97706);

  /// Success accent for use on dark brand gradients.
  static const Color successOnDark = Color(0xFF6EE7B7);
  static const Color error = Color(0xFFE11D48);

  /// Informational / contact actions (calls, links). Replaces raw Colors.blue.
  static const Color info = Color(0xFF2563EB);

  /// WhatsApp brand green - only for WhatsApp-specific actions.
  static const Color whatsapp = Color(0xFF25D366);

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
  static const Color background = Color(0xFFF6F7FB);

  /// Card and sheet surface.
  static const Color surface = Color(0xFFFFFFFF);

  /// Muted fill for inset fields, chips and icon wells.
  static const Color surfaceMuted = Color(0xFFF1F3F9);

  /// Hairline border.
  static const Color border = Color(0xFFE4E7F0);

  /// Divider between list rows.
  static const Color divider = Color(0xFFEEF0F6);

  static const Color textPrimary = Color(0xFF0B1220);
  static const Color textSecondary = Color(0xFF545E72);
  static const Color textTertiary = Color(0xFF8C95A8);
  static const Color disabled = Color(0xFFCDD3DF);

  /// Header band colors (white, matching the light theme).
  static const List<Color> heroColors = [surface, surface];

  // =========================================================================
  // CHARTS
  // =========================================================================

  static const Color chartPrimary = Color(0xFF4F46E5);
  static const Color chartAccent = accent;
  static const Color chartGrid = Color(0xFFEEF0F6);
  static const Color chartTooltip = Color(0xFF0B1220);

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
  static const double radiusXl = 24.0;
  static const double radiusFull = 100.0;

  // =========================================================================
  // ELEVATION - soft, low-contrast, tinted with the brand
  // =========================================================================

  static BoxShadow get shadowSm => BoxShadow(
    color: const Color(0xFF1E1B4B).withValues(alpha: 0.04),
    blurRadius: 8,
    offset: const Offset(0, 1),
  );

  static BoxShadow get shadowMd => BoxShadow(
    color: const Color(0xFF1E1B4B).withValues(alpha: 0.06),
    blurRadius: 16,
    offset: const Offset(0, 4),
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
    border: Border.all(color: border.withValues(alpha: 0.7)),
    boxShadow: [shadowSm],
  );

  static BoxDecoration get cardDecorationFlat => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(radiusLg),
    border: Border.all(color: border),
  );

  // =========================================================================
  // TYPE SCALE - Inter, tight tracking on display sizes
  // =========================================================================

  static TextStyle _inter({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle get headingLg => _inter(
    size: 26,
    weight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.8,
    height: 1.15,
  );

  static TextStyle get headingMd => _inter(
    size: 18,
    weight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.4,
    height: 1.25,
  );

  static TextStyle get headingSm => _inter(
    size: 16,
    weight: FontWeight.w600,
    color: textPrimary,
    letterSpacing: -0.2,
  );

  static TextStyle get bodyLg => _inter(
    size: 15,
    weight: FontWeight.w600,
    color: textPrimary,
    height: 1.4,
  );

  static TextStyle get bodyMd => _inter(
    size: 14,
    weight: FontWeight.w400,
    color: textSecondary,
    height: 1.45,
  );

  static TextStyle get bodySm => _inter(
    size: 12.5,
    weight: FontWeight.w400,
    color: textSecondary,
    height: 1.4,
  );

  static TextStyle get caption => _inter(
    size: 11.5,
    weight: FontWeight.w500,
    color: textTertiary,
    letterSpacing: 0.1,
  );

  static TextStyle get labelMd => _inter(
    size: 13.5,
    weight: FontWeight.w500,
    color: textSecondary,
  );

  static TextStyle get statValue => _inter(
    size: 26,
    weight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.9,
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
    textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15),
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
    textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15),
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
    textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15),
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
