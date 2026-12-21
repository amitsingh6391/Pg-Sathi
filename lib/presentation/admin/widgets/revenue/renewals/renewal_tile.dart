import 'package:material_ui/material_ui.dart';

import '../../../../core/app_ui_constants.dart';
import '../../../utils/admin_contact_helper.dart';
import '../revenue_metrics.dart';

/// Display data for one owner in the renewals list.
class RenewalTileData {
  const RenewalTileData({
    required this.ownerName,
    required this.libraryName,
    required this.phone,
    required this.amount,
    required this.badge,
    required this.badgeColor,
    required this.whatsAppMessage,
    this.isAtRisk = false,
  });

  final String ownerName;
  final String libraryName;
  final String phone;
  final double amount;
  final String badge;
  final Color badgeColor;
  final String whatsAppMessage;
  final bool isAtRisk;
}

/// One owner row with the amount at stake and call / WhatsApp actions.
class RenewalTile extends StatelessWidget {
  const RenewalTile({super.key, required this.data});

  final RenewalTileData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.ownerName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  data.libraryName,
                  style: AppUIConstants.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: [
                    _Chip(data.badge, data.badgeColor),
                    if (data.isAtRisk)
                      _Chip('Inactive', AppUIConstants.warning),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '₹${formatCompact(data.amount)}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Call',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.phone_rounded, size: 18, color: AppUIConstants.info),
            onPressed: () => _call(context),
          ),
          IconButton(
            tooltip: 'WhatsApp',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.message_rounded, size: 18, color: AppUIConstants.success),
            onPressed: () => _whatsApp(context),
          ),
        ],
      ),
    );
  }

  Future<void> _call(BuildContext context) async {
    final ok = await AdminContactHelper.callOwner(data.phone);
    if (!ok && context.mounted) {
      _showError(context, 'Could not open phone dialer');
    }
  }

  Future<void> _whatsApp(BuildContext context) async {
    final ok = await AdminContactHelper.sendWhatsApp(
      phone: data.phone,
      message: data.whatsAppMessage,
    );
    if (!ok && context.mounted) _showError(context, 'Could not open WhatsApp');
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppUIConstants.error),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
