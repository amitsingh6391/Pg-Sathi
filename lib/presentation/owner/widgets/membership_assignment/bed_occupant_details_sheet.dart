import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/membership.dart';
import '../../../core/app_ui_constants.dart';
import '../sheet_chrome.dart';

/// Opens a bottom sheet with the tenants holding [bedLabel]: name, phone,
/// status, plan, valid-till date and any balance due.
///
/// [occupants] are the active and reserved stays on the bed, including
/// advance bookings that start later.
void showBedOccupantDetailsSheet(
  BuildContext context, {
  required String bedLabel,
  required List<Membership> occupants,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) =>
        _BedOccupantsSheet(bedLabel: bedLabel, occupants: occupants),
  );
}

/// Active and reserved stays on one bed, active ones first.
List<Membership> sortedBedOccupants(Iterable<Membership> memberships) {
  final list = memberships
      .where(
        (m) =>
            m.status == MembershipStatus.active ||
            m.status == MembershipStatus.pendingPayment,
      )
      .toList();
  list.sort((a, b) {
    final aActive = a.status == MembershipStatus.active ? 0 : 1;
    final bActive = b.status == MembershipStatus.active ? 0 : 1;
    if (aActive != bActive) return aActive.compareTo(bActive);
    return a.startDate.compareTo(b.startDate);
  });
  return list;
}

class _BedOccupantsSheet extends StatelessWidget {
  const _BedOccupantsSheet({required this.bedLabel, required this.occupants});

  final String bedLabel;
  final List<Membership> occupants;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppUIConstants.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.bed_rounded,
                      color: AppUIConstants.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bedLabel,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppUIConstants.textPrimary,
                          ),
                        ),
                        Text(
                          occupants.isEmpty
                              ? 'Currently vacant'
                              : '${occupants.length} active '
                                    '${occupants.length == 1 ? 'stay' : 'stays'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppUIConstants.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppUIConstants.textTertiary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (occupants.isEmpty)
                const Text(
                  'This bed is currently vacant.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppUIConstants.textSecondary,
                  ),
                )
              else
                ...occupants.map((m) => _OccupantCard(membership: m)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One tenant on the bed, with a 2x2 detail grid.
class _OccupantCard extends StatelessWidget {
  const _OccupantCard({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context) {
    final m = membership;
    final hasName = m.studentName != null && m.studentName!.trim().isNotEmpty;
    final name = hasName ? m.studentName!.trim() : m.phoneNumber;
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysLeft = m.endDate.difference(today).inDays;
    final Color expiryColor = daysLeft < 0
        ? AppUIConstants.error
        : (daysLeft <= 7 ? AppUIConstants.warning : AppUIConstants.success);

    final remaining = m.paymentBreakdown?.amountRemaining ?? 0;
    final hasBalance = m.hasPartialPayment && remaining > 0;
    final isUpcoming = m.startDate.isAfter(now);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppUIConstants.primary,
                        AppUIConstants.primaryLight,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppUIConstants.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.phoneNumber,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppUIConstants.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusPill(membership: m, isUpcoming: isUpcoming),
              ],
            ),
          ),
          Container(height: 1, color: AppUIConstants.divider),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.workspace_premium_rounded,
                        label: 'Plan',
                        value: m.planDisplayLabel,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.currency_rupee_rounded,
                        label: 'Rent / month',
                        value: m.monthlyRent == null
                            ? 'Not set'
                            : '₹${m.monthlyRent!.round()}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.event_available_rounded,
                        label: daysLeft < 0 ? 'Expired' : 'Valid Till',
                        value: DateFormat('dd MMM yyyy').format(m.endDate),
                        valueColor: expiryColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: hasBalance
                          ? _InfoTile(
                              icon: Icons.account_balance_wallet_rounded,
                              label: 'Balance Due',
                              value: '₹${remaining.round()}',
                              valueColor: AppUIConstants.warning,
                            )
                          : _InfoTile(
                              icon: Icons.login_rounded,
                              label: isUpcoming ? 'Starts' : 'Since',
                              value: DateFormat(
                                'dd MMM yyyy',
                              ).format(m.startDate),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Status pill: Active, Reserved (awaiting payment) or Upcoming (future start).
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.membership, required this.isUpcoming});

  final Membership membership;
  final bool isUpcoming;

  @override
  Widget build(BuildContext context) {
    final isReserved = membership.status == MembershipStatus.pendingPayment;
    final (Color color, String label) = isReserved
        ? (AppUIConstants.warning, 'Reserved')
        : isUpcoming
        ? (AppUIConstants.primary, 'Upcoming')
        : (AppUIConstants.success, 'Active');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppUIConstants.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppUIConstants.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppUIConstants.textTertiary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? AppUIConstants.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
