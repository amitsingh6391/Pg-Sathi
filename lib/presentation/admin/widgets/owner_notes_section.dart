import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection_container.dart';
import '../../../domain/entities/owner_note.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/owner_note_cubit.dart';
import '../utils/follow_up_date_utils.dart';
import 'follow_up_date_picker.dart';

/// Shared admin notes section for an owner.
/// Used in both OwnerCard (Manage Owners) and Library Analytics.
class OwnerNotesSection extends StatefulWidget {
  const OwnerNotesSection({
    super.key,
    required this.ownerId,
    required this.adminId,
    this.compact = false,
    this.readOnly = false,
    this.initiallyExpanded = true,
  });

  final String ownerId;
  final String adminId;
  final bool compact;

  /// Hides add / edit / delete; notes are display-only.
  final bool readOnly;
  final bool initiallyExpanded;

  @override
  State<OwnerNotesSection> createState() => _OwnerNotesSectionState();
}

class _OwnerNotesSectionState extends State<OwnerNotesSection> {
  late final OwnerNoteCubit _cubit;
  final _controller = TextEditingController();
  bool _isAdding = false;
  DateTime? _pendingFollowUp;

  /// Read-only mode stays collapsed so no Firestore read happens until opened.
  late bool _expanded = !widget.readOnly && widget.initiallyExpanded;

  @override
  void initState() {
    super.initState();
    _cubit = sl<OwnerNoteCubit>();
    if (_expanded) _cubit.loadNotes(widget.ownerId);
  }

  void _expand() {
    setState(() => _expanded = true);
    _cubit.loadNotes(widget.ownerId);
  }

  @override
  void didUpdateWidget(covariant OwnerNotesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ownerId != widget.ownerId && _expanded) {
      _cubit.loadNotes(widget.ownerId);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    _controller.dispose();
    super.dispose();
  }

  void _handleAdd() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _cubit.addNote(
      ownerId: widget.ownerId,
      adminId: widget.adminId,
      noteText: text,
      followUpDate: _pendingFollowUp,
    );
    _controller.clear();
    setState(() {
      _isAdding = false;
      _pendingFollowUp = null;
    });
  }

  void _showEditDialog(OwnerNote note) {
    final editController = TextEditingController(text: note.note);
    var followUpDate = note.followUpDate;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: editController,
                maxLines: 3,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              FollowUpDatePicker(
                date: followUpDate,
                onChanged: (date) => setDialogState(() => followUpDate = date),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final newText = editController.text.trim();
                if (newText.isNotEmpty) {
                  _cubit.updateNote(
                    note.copyWith(
                      note: newText,
                      followUpDate: followUpDate,
                      clearFollowUpDate: followUpDate == null,
                    ),
                  );
                }
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(OwnerNote note) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _cubit.deleteNote(note.id);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppUIConstants.error,
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_expanded) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: InkWell(
          onTap: _expand,
          child: Row(
            children: [
              Icon(
                Icons.sticky_note_2_rounded,
                size: 16,
                color: AppUIConstants.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'View admin notes',
                style: AppUIConstants.bodySm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppUIConstants.primary,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return BlocProvider<OwnerNoteCubit>.value(
      value: _cubit,
      child: BlocBuilder<OwnerNoteCubit, OwnerNoteState>(
        builder: (context, state) {
          return Container(
            margin: EdgeInsets.only(top: widget.compact ? 12 : 0),
            padding: EdgeInsets.all(widget.compact ? 12 : 14),
            decoration: BoxDecoration(
              color: AppUIConstants.surface.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppUIConstants.border.withValues(alpha: 0.3),
                width: 0.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Icon(
                      Icons.sticky_note_2_rounded,
                      size: 16,
                      color: AppUIConstants.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Admin Notes',
                      style: AppUIConstants.bodySm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppUIConstants.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (!_isAdding && !widget.readOnly)
                      GestureDetector(
                        onTap: () => setState(() => _isAdding = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppUIConstants.primary.withValues(
                              alpha: 0.1,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 14,
                                color: AppUIConstants.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Add',
                                style: AppUIConstants.caption.copyWith(
                                  color: AppUIConstants.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),

                // Add note input
                if (_isAdding) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppUIConstants.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _controller,
                          maxLines: 2,
                          autofocus: true,
                          style: AppUIConstants.bodySm,
                          decoration: InputDecoration(
                            hintText: 'Type your note...',
                            hintStyle: AppUIConstants.caption.copyWith(
                              color: AppUIConstants.textTertiary,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onSubmitted: (_) => _handleAdd(),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            FollowUpDatePicker(
                              date: _pendingFollowUp,
                              onChanged: (date) =>
                                  setState(() => _pendingFollowUp = date),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _isAdding = false;
                                  _pendingFollowUp = null;
                                });
                                _controller.clear();
                              },
                              child: Text(
                                'Cancel',
                                style: AppUIConstants.caption.copyWith(
                                  color: AppUIConstants.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: _handleAdd,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppUIConstants.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Save',
                                  style: AppUIConstants.caption.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                // Notes list
                if (state.isLoading && state.notes.isEmpty) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppUIConstants.primary,
                      ),
                    ),
                  ),
                ] else if (state.notes.isEmpty && !_isAdding) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No notes yet',
                        style: AppUIConstants.caption.copyWith(
                          color: AppUIConstants.textTertiary,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  ...state.notes.map(
                    (note) => _NoteTile(
                      note: note,
                      onEdit: widget.readOnly
                          ? null
                          : () => _showEditDialog(note),
                      onDelete: widget.readOnly
                          ? null
                          : () => _showDeleteDialog(note),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({
    required this.note,
    required this.onEdit,
    required this.onDelete,
  });

  final OwnerNote note;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final followUp = note.followUpDate;
    final followUpColor =
        followUp != null && FollowUpDateUtils.isOverdue(followUp)
        ? AppUIConstants.error
        : AppUIConstants.primary;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppUIConstants.border.withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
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
          if (followUp != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.phone_callback_rounded,
                  size: 12,
                  color: followUpColor,
                ),
                const SizedBox(width: 4),
                Text(
                  'Call ${FollowUpDateUtils.format(followUp)}',
                  style: AppUIConstants.caption.copyWith(
                    color: followUpColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                _formatDate(note.createdAt),
                style: AppUIConstants.caption.copyWith(
                  color: AppUIConstants.textTertiary,
                  fontSize: 10,
                ),
              ),
              const Spacer(),
              if (onEdit != null) ...[
                GestureDetector(
                  onTap: onEdit,
                  child: Icon(
                    Icons.edit_rounded,
                    size: 14,
                    color: AppUIConstants.textTertiary,
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: onDelete,
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 14,
                    color: AppUIConstants.error.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
