import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../domain/entities/revenue_stats.dart';
import '../../../../core/app_ui_constants.dart';
import '../revenue_card.dart';
import '../revenue_metrics.dart';
import 'renewal_tile.dart';

enum _Bucket {
  week('≤ 7 days'),
  fortnight('8–15 days'),
  month('16–30 days'),
  lapsed('Lapsed');

  const _Bucket(this.label);
  final String label;
}

/// Owners to follow up with: renewals due soon, and lapsed owners to win back.
class RevenueRenewalsSection extends StatefulWidget {
  const RevenueRenewalsSection({
    super.key,
    required this.upcoming,
    required this.lapsed,
  });

  final UpcomingRenewals upcoming;
  final List<FailedRenewal> lapsed;

  @override
  State<RevenueRenewalsSection> createState() => _RevenueRenewalsSectionState();
}

class _RevenueRenewalsSectionState extends State<RevenueRenewalsSection> {
  static const _collapsedCount = 6;
  static final _dateFormat = DateFormat('MMM d');

  _Bucket _bucket = _Bucket.week;
  bool _showAll = false;

  int _count(_Bucket bucket) => switch (bucket) {
    _Bucket.week => widget.upcoming.next7Days.length,
    _Bucket.fortnight => widget.upcoming.next15Days.length,
    _Bucket.month => widget.upcoming.next30Days.length,
    _Bucket.lapsed => widget.lapsed.length,
  };

  List<RenewalTileData> _tiles() => switch (_bucket) {
    _Bucket.week => _upcomingTiles(widget.upcoming.next7Days),
    _Bucket.fortnight => _upcomingTiles(widget.upcoming.next15Days),
    _Bucket.month => _upcomingTiles(widget.upcoming.next30Days),
    _Bucket.lapsed => [
      for (final r in widget.lapsed)
        RenewalTileData(
          ownerName: r.ownerName,
          libraryName: r.libraryName,
          phone: r.ownerPhone,
          amount: r.missedAmount,
          badge: r.daysSinceExpiry == 0
              ? 'Expired today'
              : 'Expired ${r.daysSinceExpiry}d ago',
          badgeColor: AppUIConstants.error,
          whatsAppMessage:
              'Hi ${r.ownerName}, your ${r.libraryName} subscription expired '
              'on ${_dateFormat.format(r.expiredDate)}. Renew now to keep '
              'your library running smoothly.',
        ),
    ],
  };

  List<RenewalTileData> _upcomingTiles(List<RenewalInfo> renewals) => [
    for (final r in renewals)
      RenewalTileData(
        ownerName: r.ownerName,
        libraryName: r.libraryName,
        phone: r.ownerPhone,
        amount: r.renewalAmount,
        badge: r.daysUntilRenewal <= 0
            ? 'Ends today'
            : 'In ${r.daysUntilRenewal + 1}d • ${_dateFormat.format(r.renewalDate)}',
        badgeColor: r.daysUntilRenewal < 7
            ? AppUIConstants.warning
            : AppUIConstants.accent,
        isAtRisk: r.isAtRisk,
        whatsAppMessage:
            'Hi ${r.ownerName}, your ${r.libraryName} subscription ends on '
            '${_dateFormat.format(r.renewalDate)}. Renew to continue without '
            'interruption.',
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final tiles = _tiles();
    final visible = _showAll ? tiles : tiles.take(_collapsedCount).toList();
    final atRisk = widget.upcoming.atRiskAmount;

    return RevenueCard(
      title: 'Renewals & Follow-ups',
      subtitle: atRisk > 0
          ? '₹${formatCompact(atRisk)} due this week is from inactive libraries'
          : 'Owners to contact before or after their plan ends',
      trailing: '₹${formatCompact(widget.upcoming.totalRevenue)} due in 30d',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final bucket in _Bucket.values) ...[
                  ChoiceChip(
                    label: Text('${bucket.label} (${_count(bucket)})'),
                    selected: _bucket == bucket,
                    onSelected: (_) => setState(() {
                      _bucket = bucket;
                      _showAll = false;
                    }),
                    labelStyle: const TextStyle(fontSize: 11),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (tiles.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  _bucket == _Bucket.lapsed
                      ? 'No lapsed owners'
                      : 'No renewals in this window',
                  style: TextStyle(color: AppUIConstants.textSecondary),
                ),
              ),
            )
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) Divider(height: 1, color: AppUIConstants.divider),
              RenewalTile(data: visible[i]),
            ],
          if (tiles.length > _collapsedCount)
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: () => setState(() => _showAll = !_showAll),
                child: Text(
                  _showAll ? 'Show less' : 'Show all ${tiles.length}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
