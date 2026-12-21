import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/owner_note.dart';
import '../../../core/app_ui_constants.dart';
import '../../utils/follow_up_date_utils.dart';
import '../follow_up_date_picker.dart';

/// One scheduled owner call: who to call, the note, and the actions to take.
class FollowUpCallTile extends StatelessWidget {
  const FollowUpCallTile({
    super.key,
    required this.note,
    required this.ownerName,
    this.libraryName,
    this.onCall,
    this.onWhatsApp,
    required this.onReschedule,
    required this.onDone,
    this.otherNotes = const [],
  });

  final OwnerNote note;
  final String ownerName;
  final String? libraryName;

  /// The owner's other notes, shown for context before calling.
  final List<OwnerNote> otherNotes;

  /// Null when the owner has no library, so there is no phone number to use.
  final VoidCallback? onCall;
  final VoidCallback? onWhatsApp;
  final ValueChanged<DateTime> onReschedule;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppUIConstants.spacingSm),
      padding: const EdgeInsets.all(AppUIConstants.spacingMd),
      decoration: AppUIConstants.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ownerName,
            style: AppUIConstants.bodyMd.copyWith(
              fontWeight: FontWeight.w600,
              color: AppUIConstants.textPrimary,
            ),
          ),
          if (libraryName != null)
            Text(
              libraryName!,
              style: AppUIConstants.caption.copyWith(
                color: AppUIConstants.textSecondary,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            note.note,
            style: AppUIConstants.bodySm.copyWith(
              color: AppUIConstants.textPrimary,
              height: 1.4,
            ),
          ),
          if (otherNotes.isNotEmpty) _OtherNotes(notes: otherNotes),
          const SizedBox(height: 10),
          Row(
            children: [
              _ActionIcon(
                icon: Icons.call_rounded,
                color: AppUIConstants.success,
                tooltip: 'Call',
                onTap: onCall,
              ),
              _ActionIcon(
                icon: Icons.chat_rounded,
                color: AppUIConstants.accent,
                tooltip: 'WhatsApp',
                onTap: onWhatsApp,
              ),
              const Spacer(),
              FollowUpDatePicker(
                date: note.followUpDate,
                onChanged: (date) =>
                    date == null ? onDone() : onReschedule(date),
              ),
              IconButton(
                icon: const Icon(Icons.check_circle_outline_rounded),
                color: AppUIConstants.success,
                tooltip: 'Mark done',
                onPressed: onDone,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OtherNotes extends StatelessWidget {
  const _OtherNotes({required this.notes});

  final List<OwnerNote> notes;

  @override
  Widget build(BuildContext context) {
    // ExpansionTile paints a ListTile, which needs its own Material inside the card's DecoratedBox.
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          dense: true,
          title: Text(
            'Other notes (${notes.length})',
            style: AppUIConstants.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppUIConstants.primary,
            ),
          ),
          children: [
            for (final note in notes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.note,
                      style: AppUIConstants.bodySm.copyWith(
                        color: AppUIConstants.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    if (note.createdAt != null)
                      Text(
                        FollowUpDateUtils.format(note.createdAt!),
                        style: AppUIConstants.caption.copyWith(
                          color: AppUIConstants.textTertiary,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon),
      color: color,
      tooltip: tooltip,
      onPressed: onTap,
    );
  }
}
