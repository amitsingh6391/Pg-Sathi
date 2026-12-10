import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/library_summary.dart';
import '../../../core/app_ui_constants.dart';

/// Display label, colour and expiry text for a library's subscription.
class LibrarySubscriptionStyle {
  LibrarySubscriptionStyle(LibrarySummary library)
    : statusLabel = _label(library.effectiveSubscriptionStatus),
      statusColor = _statusColor(library.effectiveSubscriptionStatus),
      expiryText = _expiryText(library),
      expiryColor = _expiryColor(library);

  final String statusLabel;
  final Color statusColor;
  final String? expiryText;
  final Color expiryColor;

  static final _dateFormat = DateFormat('MMM d, yyyy');

  static String _label(String status) {
    switch (status) {
      case 'none':
        return 'No subscription';
      case 'pendingverification':
        return 'Pending verification';
      default:
        return status[0].toUpperCase() + status.substring(1);
    }
  }

  static Color _statusColor(String status) {
    switch (status) {
      case 'active':
        return AppUIConstants.success;
      case 'pending':
      case 'pendingverification':
        return AppUIConstants.warning;
      case 'expired':
        return AppUIConstants.error;
      default:
        return AppUIConstants.textSecondary;
    }
  }

  static String? _expiryText(LibrarySummary library) {
    final endDate = library.subscriptionEndDate;
    if (endDate == null) return null;
    final date = _dateFormat.format(endDate);

    if (library.isSubscriptionExpired) {
      final daysAgo = DateTime.now().difference(endDate).inDays;
      final ago = daysAgo == 0
          ? 'today'
          : daysAgo == 1
          ? 'yesterday'
          : '$daysAgo days ago';
      return 'Expired $ago • $date';
    }

    final days = library.daysRemaining ?? 0;
    final left = days == 0
        ? 'Expires today'
        : days == 1
        ? 'Expires tomorrow'
        : 'Expires in $days days';
    return '$left • $date';
  }

  static Color _expiryColor(LibrarySummary library) {
    if (library.isSubscriptionExpired) return AppUIConstants.error;
    final days = library.daysRemaining;
    if (days == null) return AppUIConstants.textSecondary;
    if (days <= 7) return AppUIConstants.error;
    if (days <= 15) return AppUIConstants.warning;
    if (days <= 30) return AppUIConstants.accent;
    return AppUIConstants.success;
  }
}
