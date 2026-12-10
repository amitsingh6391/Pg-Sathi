import 'package:material_ui/material_ui.dart';
import 'package:unicons/unicons.dart';

import '../../../../domain/entities/owner_interest.dart';
import '../../../core/app_ui_constants.dart';

/// Interested / not interested markers for an owner. Tapping the active
/// marker clears it.
class OwnerInterestToggle extends StatelessWidget {
  const OwnerInterestToggle({
    super.key,
    required this.interest,
    required this.onChanged,
  });

  final OwnerInterest? interest;
  final ValueChanged<OwnerInterest?> onChanged;

  void _select(OwnerInterest value) =>
      onChanged(interest == value ? null : value);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('Interest', style: AppUIConstants.caption),
        const Spacer(),
        _InterestPill(
          label: 'Interested',
          icon: UniconsLine.thumbs_up,
          color: AppUIConstants.success,
          isSelected: interest == OwnerInterest.interested,
          onTap: () => _select(OwnerInterest.interested),
        ),
        const SizedBox(width: AppUIConstants.spacingXs),
        _InterestPill(
          label: 'Not interested',
          icon: UniconsLine.thumbs_down,
          color: AppUIConstants.error,
          isSelected: interest == OwnerInterest.notInterested,
          onTap: () => _select(OwnerInterest.notInterested),
        ),
      ],
    );
  }
}

/// Read-only marker shown next to an owner's name. Renders nothing when unset.
class OwnerInterestTag extends StatelessWidget {
  const OwnerInterestTag({super.key, required this.interest});

  final OwnerInterest interest;

  @override
  Widget build(BuildContext context) {
    final isInterested = interest == OwnerInterest.interested;
    final color = isInterested ? AppUIConstants.success : AppUIConstants.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isInterested ? UniconsLine.thumbs_up : UniconsLine.thumbs_down,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 2),
          Text(
            isInterested ? 'Interested' : 'Not interested',
            style: AppUIConstants.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InterestPill extends StatelessWidget {
  const _InterestPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? AppUIConstants.surface : color;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: AppUIConstants.spacingSm,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppUIConstants.caption.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
