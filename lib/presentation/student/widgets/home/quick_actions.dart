import 'package:material_ui/material_ui.dart';

import '../../../core/app_ui_constants.dart';

/// One row for [HomeQuickActions].
class HomeQuickAction {
  const HomeQuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.status,
    this.statusColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// One line of context under the label, e.g. "Payment history & receipts".
  final String? subtitle;

  /// Short state shown as a pill on the right, e.g. "Verified".
  final String? status;

  /// Colour for [status]. Falls back to neutral when null.
  final Color? statusColor;
}

/// Stacked action list: each row explains what it opens and, where relevant,
/// the current state in words. A null [HomeQuickAction.onTap] dims the row.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({super.key, required this.actions});

  final List<HomeQuickAction> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusLg),
        border: Border.all(color: AppUIConstants.border),
        boxShadow: [AppUIConstants.shadowSm],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, indent: 72, endIndent: 16),
            _QuickActionRow(action: actions[i]),
          ],
        ],
      ),
    );
  }
}

class _QuickActionRow extends StatelessWidget {
  const _QuickActionRow({required this.action});

  final HomeQuickAction action;

  @override
  Widget build(BuildContext context) {
    final enabled = action.onTap != null;
    final pillColor = action.statusColor ?? AppUIConstants.textSecondary;

    return Semantics(
      button: true,
      enabled: enabled,
      label: action.label,
      value: action.status,
      child: InkWell(
        onTap: action.onTap,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppUIConstants.primarySoft,
                    borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
                  ),
                  child: Icon(
                    action.icon,
                    color: AppUIConstants.primaryLight,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action.label,
                        style: AppUIConstants.bodyLg,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (action.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          action.subtitle!,
                          style: AppUIConstants.bodySm,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (action.status != null) ...[
                  const SizedBox(width: 8),
                  _StatusPill(label: action.status!, color: pillColor),
                ],
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppUIConstants.textTertiary,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
