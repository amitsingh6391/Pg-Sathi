import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/library_summary.dart';
import '../../../core/app_ui_constants.dart';
import '../../cubit/admin_analytics_cubit.dart';
import '../owner_notes_section.dart';
import 'library_actions.dart';
import 'owner_interest_toggle.dart';
import 'library_subscription_style.dart';

/// Admin list card for a single library: identity, subscription, contact actions.
class LibraryCard extends StatelessWidget {
  const LibraryCard({super.key, required this.library, this.branchCount = 1});

  final LibrarySummary library;

  /// Number of libraries this owner has; a badge is shown when above 1.
  final int branchCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppUIConstants.spacingMd),
      decoration: AppUIConstants.cardDecoration,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppUIConstants.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(library: library, branchCount: branchCount),
                const SizedBox(height: AppUIConstants.spacingMd),
                _SubscriptionStrip(library: library),
                const SizedBox(height: AppUIConstants.spacingMd),
                _InfoRow(library: library),
                const SizedBox(height: AppUIConstants.spacingSm),
                OwnerInterestToggle(
                  interest: library.ownerInterest,
                  onChanged: (interest) => context
                      .read<AdminAnalyticsCubit>()
                      .updateOwnerInterest(library.ownerId, interest),
                ),
                const SizedBox(height: AppUIConstants.spacingSm),
                OwnerNotesSection(
                  ownerId: library.ownerId,
                  adminId: FirebaseAuth.instance.currentUser?.uid ?? '',
                  compact: true,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppUIConstants.divider),
          _ActionBar(library: library),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.library, required this.branchCount});

  final LibrarySummary library;
  final int branchCount;

  @override
  Widget build(BuildContext context) {
    final occupancyColor = _occupancyColor(library.occupancyPercent);
    final initial = library.libraryName.isNotEmpty
        ? library.libraryName[0].toUpperCase()
        : 'L';

    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppUIConstants.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppUIConstants.radiusSm),
          ),
          child: Text(
            initial,
            style: TextStyle(
              color: AppUIConstants.primary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: AppUIConstants.spacingMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                library.libraryName,
                style: AppUIConstants.bodyLg.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                [
                  library.ownerName,
                  if (library.area != null) library.area!,
                ].join(' • '),
                style: AppUIConstants.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (branchCount > 1) ...[
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppUIConstants.spacingSm,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: AppUIConstants.secondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
            ),
            child: Text(
              '$branchCount branches',
              style: AppUIConstants.caption.copyWith(
                color: AppUIConstants.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppUIConstants.spacingXs),
        ],
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppUIConstants.spacingSm,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: occupancyColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
          ),
          child: Text(
            '${library.formattedOccupancy} full',
            style: AppUIConstants.caption.copyWith(
              color: occupancyColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  static Color _occupancyColor(double percent) {
    if (percent >= 80) return AppUIConstants.success;
    if (percent >= 50) return AppUIConstants.accent;
    if (percent >= 25) return AppUIConstants.warning;
    return AppUIConstants.textTertiary;
  }
}

class _SubscriptionStrip extends StatelessWidget {
  const _SubscriptionStrip({required this.library});

  final LibrarySummary library;

  @override
  Widget build(BuildContext context) {
    final style = LibrarySubscriptionStyle(library);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppUIConstants.spacingMd,
        vertical: AppUIConstants.spacingSm,
      ),
      decoration: BoxDecoration(
        color: style.statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppUIConstants.radiusSm),
      ),
      child: Row(
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            size: 18,
            color: style.statusColor,
          ),
          const SizedBox(width: AppUIConstants.spacingSm),
          Text(
            style.statusLabel,
            style: AppUIConstants.bodySm.copyWith(
              color: style.statusColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (style.expiryText != null) ...[
            const SizedBox(width: AppUIConstants.spacingSm),
            Expanded(
              child: Text(
                style.expiryText!,
                style: AppUIConstants.caption.copyWith(
                  color: style.expiryColor,
                ),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.library});

  final LibrarySummary library;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppUIConstants.spacingLg,
      runSpacing: AppUIConstants.spacingSm,
      children: [
        _InfoItem(
          icon: Icons.event_seat_rounded,
          text: '${library.activeMemberships}/${library.totalSeats} seats',
        ),
        _InfoItem(icon: Icons.phone_rounded, text: library.ownerPhone),
        _InfoItem(
          icon: Icons.calendar_today_rounded,
          text: 'Joined ${DateFormat('MMM d, yyyy').format(library.createdAt)}',
        ),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppUIConstants.textTertiary),
        const SizedBox(width: 4),
        Text(text, style: AppUIConstants.caption),
      ],
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.library});

  final LibrarySummary library;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppUIConstants.spacingSm),
      child: Row(
        children: [
          _ActionButton(
            icon: Icons.phone_rounded,
            label: 'Call',
            color: AppUIConstants.info,
            onTap: () => callLibraryOwner(context, library),
          ),
          _ActionButton(
            icon: Icons.message_rounded,
            label: 'WhatsApp',
            color: AppUIConstants.success,
            onTap: () => whatsAppLibraryOwner(context, library),
          ),
          _ActionButton(
            icon: Icons.notifications_active_rounded,
            label: 'Notify',
            color: AppUIConstants.primary,
            onTap: () => showSendNotificationDialog(context, library),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: AppUIConstants.textSecondary),
            onSelected: (_) => showDeleteLibraryDialog(context, library),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_sweep_rounded,
                      size: 18,
                      color: AppUIConstants.error,
                    ),
                    const SizedBox(width: AppUIConstants.spacingSm),
                    Text(
                      'Delete all data',
                      style: TextStyle(color: AppUIConstants.error),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16, color: color),
        label: Text(label, style: TextStyle(color: color, fontSize: 12)),
      ),
    );
  }
}
