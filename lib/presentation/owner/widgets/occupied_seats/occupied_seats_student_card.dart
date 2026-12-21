import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/app_ui_constants.dart';
import '../../../../domain/entities/library.dart';
import '../../../../domain/entities/membership.dart';
import '../../../../domain/usecases/get_occupied_beds.dart';
import '../room_setup/room_setup_widgets.dart';
import '../student_details_bottom_sheet.dart';
import 'resident_status.dart';
import 'student_card_sections.dart';

/// Resident card, same layout as Library Manager's student card.
/// Extracted from occupied_seats_screen.dart for maintainability.
class OccupiedBedsStudentCard extends StatelessWidget {
  const OccupiedBedsStudentCard({
    super.key,
    required this.bedInfo,
    required this.isActionInProgress,
    required this.onCancel,
    required this.onEdit,
    required this.onSendReminder,
    required this.onConvertPending,
    required this.libraryId,
    required this.library,
    this.highlightQuery,
    this.onReassign,
    this.onRefund,
    this.showExpired = false,
    this.showCancelled = false,
  });

  final OccupiedBedInfo bedInfo;
  final bool isActionInProgress;
  final VoidCallback onCancel;
  final VoidCallback onEdit;
  final VoidCallback onSendReminder;
  final void Function(OccupiedBedInfo resident, {bool forUpcomingPlan})
  onConvertPending;
  final VoidCallback? onReassign;
  final VoidCallback? onRefund;
  final String libraryId;
  final Library library;
  final String? highlightQuery;
  final bool showExpired;

  /// Read-only card for a cancelled stay: shows a Cancelled badge and no
  /// action footer (the stay is kept for records).
  final bool showCancelled;

  @override
  Widget build(BuildContext context) {
    final isPending = bedInfo.isReserved;
    final hasPartialPayment = bedInfo.membership.hasPartialPayment;
    final isExpiring = bedInfo.isExpiringSoon;
    final isExpired = bedInfo.isExpired;
    // Check if there is an active upcoming plan (payment complete, status = active).
    // If there is, hide Reassign and Remind buttons
    final hasActiveUpcomingPlan =
        bedInfo.upcomingMembership != null &&
        bedInfo.upcomingMembership!.status == MembershipStatus.active;
    final needsFuturePlanPayment = bedInfo.hasFuturePendingPlanNeedingPayment;
    VoidCallback? onCompletePayment;
    if (!isPending && !isExpired) {
      if (hasPartialPayment) {
        onCompletePayment = () => onConvertPending(bedInfo);
      } else if (needsFuturePlanPayment) {
        onCompletePayment = () =>
            onConvertPending(bedInfo, forUpcomingPlan: true);
      }
    }
    final labelParts = bedInfo.bedLabel.split(' · ');
    final roomLabel = labelParts.first;
    final bedLabel = labelParts.length > 1 ? labelParts.last : bedInfo.bedLabel;
    final monthlyRent = bedInfo.membership.monthlyRent;
    final paymentNotes = bedInfo.membership.paymentBreakdown?.notes;
    final isUpcoming = bedInfo.isUpcoming;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _showStudentDetails(context, bedInfo),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              // Header: avatar, name + phone, status pill
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ResidentAvatar(
                      name: bedInfo.displayName,
                      avatarUrl: bedInfo.studentAvatarUrl,
                      color: isPending
                          ? AppUIConstants.warning
                          : AppUIConstants.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHighlightedText(
                            bedInfo.displayName,
                            highlightQuery,
                            AppUIConstants.headingSm.copyWith(height: 1.2),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            bedInfo.studentPhone ??
                                bedInfo.membership.planDisplayLabel,
                            style: AppUIConstants.bodySm,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (showCancelled)
                      _buildCancelledBadge()
                    else if (isPending)
                      _buildPendingBadge()
                    else if (isUpcoming)
                      _buildUpcomingBadge()
                    else if (isExpired)
                      _buildExpiredBadge()
                    else if (isExpiring)
                      _buildExpiryBadge()
                    else
                      _buildActiveBadge(),
                  ],
                ),
              ),

              // Divider
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: Colors.grey.shade100,
              ),

              // Details grid (2x2): room/bed, rent, plan date, due date
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildInfoTile(
                            'Room',
                            roomLabel,
                            Icons.meeting_room_outlined,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoTile(
                            'Bed',
                            bedLabel,
                            Icons.bed_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildInfoTile(
                            'Rent',
                            monthlyRent == null
                                ? '—'
                                : formatRupees(monthlyRent),
                            Icons.currency_rupee_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoTile(
                            isUpcoming
                                ? 'Starts'
                                : (isExpired ? 'Ended' : 'Due'),
                            DateFormat('dd MMM yyyy').format(
                              isUpcoming
                                  ? bedInfo.membership.startDate
                                  : bedInfo.membership.endDate,
                            ),
                            Icons.event_outlined,
                            valueColor: isUpcoming
                                ? const Color(0xFF4F46E5)
                                : isExpired
                                ? AppUIConstants.error
                                : isExpiring
                                ? Colors.orange.shade700
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (bedInfo.upcomingMembership != null || hasPartialPayment)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Upcoming stay notice
                      if (bedInfo.upcomingMembership != null) ...[
                        _buildUpcomingMembershipNotice(
                          bedInfo.upcomingMembership!,
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Partial rent section
                      if (hasPartialPayment) ...[
                        PartialPaymentSection(
                          membership: bedInfo.membership,
                          paymentNotes: paymentNotes,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),

              // Actions Footer (none for cancelled stays)
              if (!showCancelled)
                StudentCardActions(
                  isPending: isPending,
                  isExpired: isExpired,
                  isExpiring: isExpiring,
                  hasPartialPayment: hasPartialPayment,
                  needsFuturePlanPayment: needsFuturePlanPayment,
                  hasActiveUpcomingPlan: hasActiveUpcomingPlan,
                  isActionInProgress: isActionInProgress,
                  studentPhone: bedInfo.studentPhone,
                  onReassign: onReassign,
                  onEdit: onEdit,
                  onConvertPending: () => onConvertPending(bedInfo),
                  onCompletePayment: onCompletePayment,
                  onSendReminder: onSendReminder,
                  onCancel: onCancel,
                  onRefund: onRefund,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoTile(
    String label,
    String value,
    IconData icon, {
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: Colors.grey.shade400),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.3,
                    color: valueColor ?? const Color(0xFF1a1a2e),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(
    String label,
    Color bg,
    Color border,
    Color fg, {
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpiredBadge() => _badge(
    'Expired',
    AppUIConstants.error.withValues(alpha: 0.08),
    AppUIConstants.error.withValues(alpha: 0.30),
    AppUIConstants.error,
  );

  Widget _buildCancelledBadge() => _badge(
    'Cancelled',
    AppUIConstants.surfaceMuted,
    AppUIConstants.textTertiary,
    AppUIConstants.textSecondary,
    icon: Icons.cancel_outlined,
  );

  Widget _buildPendingBadge() => _badge(
    'Pending',
    AppUIConstants.warning.withValues(alpha: 0.08),
    AppUIConstants.warning.withValues(alpha: 0.30),
    AppUIConstants.warning,
    icon: Icons.hourglass_top_rounded,
  );

  Widget _buildExpiryBadge() {
    final d = bedInfo.daysRemaining;
    final label = d == 0
        ? 'Today'
        : d == 1
        ? 'Tomorrow'
        : '${d}d left';
    return _badge(
      label,
      AppUIConstants.warning.withValues(alpha: 0.08),
      AppUIConstants.warning.withValues(alpha: 0.30),
      AppUIConstants.warning,
    );
  }

  Widget _buildUpcomingBadge() => _badge(
    'Upcoming',
    AppUIConstants.accent.withValues(alpha: 0.08),
    AppUIConstants.accent.withValues(alpha: 0.35),
    AppUIConstants.primaryLight,
    icon: Icons.schedule_rounded,
  );

  Widget _buildActiveBadge() => _badge(
    'Active',
    AppUIConstants.success.withValues(alpha: 0.08),
    AppUIConstants.success.withValues(alpha: 0.30),
    AppUIConstants.success,
    icon: Icons.check_circle_rounded,
  );

  Widget _buildUpcomingMembershipNotice(Membership upcoming) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final isActive = upcoming.status == MembershipStatus.active;
    final daysUntilStart = upcoming.startDate.difference(DateTime.now()).inDays;
    final color = isActive ? AppUIConstants.success : AppUIConstants.warning;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isActive
            ? AppUIConstants.success.withValues(alpha: 0.08)
            : AppUIConstants.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive
              ? AppUIConstants.success.withValues(alpha: 0.30)
              : AppUIConstants.warning.withValues(alpha: 0.30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isActive
                    ? Icons.check_circle_outline_rounded
                    : Icons.schedule_rounded,
                color: color,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isActive
                      ? 'Upcoming stay will start in $daysUntilStart ${daysUntilStart == 1 ? 'day' : 'days'}'
                      : 'Upcoming stay pending rent',
                  style: const TextStyle(
                    color: AppUIConstants.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Starts: ${dateFormat.format(upcoming.startDate)} • ${upcoming.planDisplayLabel}',
            style: AppUIConstants.bodySm,
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightedText(
    String text,
    String? query,
    TextStyle baseStyle,
  ) {
    if (query == null || query.trim().isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase().trim();
    final startIndex = lowerText.indexOf(lowerQuery);

    if (startIndex == -1) {
      return Text(
        text,
        style: baseStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final endIndex = startIndex + lowerQuery.length;

    return Text.rich(
      TextSpan(
        children: [
          if (startIndex > 0) TextSpan(text: text.substring(0, startIndex)),
          TextSpan(
            text: text.substring(startIndex, endIndex),
            style: TextStyle(
              backgroundColor: AppUIConstants.accent.withValues(alpha: 0.2),
              fontWeight: FontWeight.bold,
            ),
          ),
          if (endIndex < text.length) TextSpan(text: text.substring(endIndex)),
        ],
        style: baseStyle,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  void _showStudentDetails(BuildContext context, OccupiedBedInfo bedInfo) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: false,
      builder: (context) =>
          StudentDetailsBottomSheet(bedInfo: bedInfo, library: library),
    );
  }
}
