import 'package:material_ui/material_ui.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/whatsapp_revenue_stats.dart';
import '../../core/app_ui_constants.dart';

const _whatsAppColor = Color.fromARGB(255, 83, 254, 117);

class AdminWhatsAppCreditPurchasersCard extends StatelessWidget {
  const AdminWhatsAppCreditPurchasersCard({super.key, required this.stats});

  final WhatsAppRevenueStats stats;

  @override
  Widget build(BuildContext context) {
    final purchasers =
        stats.libraryUsage
            .where((item) => item.purchaseCount > 0)
            .toList(growable: false)
          ..sort((a, b) => b.amountSpent.compareTo(a.amountSpent));

    return Material(
      color: AppUIConstants.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppUIConstants.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        backgroundColor: AppUIConstants.surface,
        collapsedBackgroundColor: AppUIConstants.surface,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _whatsAppColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: FaIcon(
            FontAwesomeIcons.whatsapp,
            color: _whatsAppColor,
            size: 20,
          ),
        ),
        title: const Text(
          'WhatsApp Credit Purchases',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          purchasers.isEmpty
              ? 'No library has purchased credits'
              : '${purchasers.length} ${purchasers.length == 1 ? 'library' : 'libraries'} purchased credits',
          style: TextStyle(fontSize: 11, color: AppUIConstants.textSecondary),
        ),
        children: [
          if (purchasers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Credit purchases will appear here.',
                style: TextStyle(color: AppUIConstants.textSecondary),
              ),
            )
          else
            ...purchasers.asMap().entries.map(
              (entry) => _PurchaserTile(
                item: entry.value,
                showDivider: entry.key < purchasers.length - 1,
              ),
            ),
        ],
      ),
    );
  }
}

class _PurchaserTile extends StatelessWidget {
  const _PurchaserTile({required this.item, required this.showDivider});

  final LibraryWhatsAppCreditUsage item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.libraryName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.purchasedCredits} purchased · ${item.usedCredits} used · ${item.purchaseCount} ${item.purchaseCount == 1 ? 'purchase' : 'purchases'}',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppUIConstants.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _money(item.amountSpent),
                style: const TextStyle(
                  color: _whatsAppColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (showDivider) Divider(height: 1, color: AppUIConstants.divider),
      ],
    );
  }
}

String _money(double amount) =>
    '₹${NumberFormat('#,##,###', 'en_IN').format(amount.round())}';
