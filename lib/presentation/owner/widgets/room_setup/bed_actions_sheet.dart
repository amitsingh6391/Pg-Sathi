import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/pg_bed.dart';
import '../../../core/app_ui_constants.dart';
import '../sheet_chrome.dart';

/// What the owner chose for one bed. Exactly one of [monthlyRent] or
/// [deleteBed] is set.
class BedEditResult {
  const BedEditResult.rent(double rent) : monthlyRent = rent, deleteBed = false;

  const BedEditResult.delete() : monthlyRent = null, deleteBed = true;

  final double? monthlyRent;
  final bool deleteBed;
}

/// Opens a sheet to change one bed's rent or delete it.
///
/// [statusText] is Vacant, Occupied or Reserved. A bed with a tenant cannot
/// be deleted, and neither can the last bed of a room; [deleteBlockedReason]
/// explains why delete is disabled, and is null when delete is allowed.
Future<BedEditResult?> showBedActionsSheet(
  BuildContext context, {
  required PgBed bed,
  required String roomNumber,
  required String statusText,
  required double? currentRent,
  required String? deleteBlockedReason,
}) {
  return showModalBottomSheet<BedEditResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppUIConstants.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _BedActionsSheet(
      bed: bed,
      roomNumber: roomNumber,
      statusText: statusText,
      currentRent: currentRent,
      deleteBlockedReason: deleteBlockedReason,
    ),
  );
}

class _BedActionsSheet extends StatefulWidget {
  const _BedActionsSheet({
    required this.bed,
    required this.roomNumber,
    required this.statusText,
    required this.currentRent,
    required this.deleteBlockedReason,
  });

  final PgBed bed;
  final String roomNumber;
  final String statusText;
  final double? currentRent;
  final String? deleteBlockedReason;

  @override
  State<_BedActionsSheet> createState() => _BedActionsSheetState();
}

class _BedActionsSheetState extends State<_BedActionsSheet> {
  late final TextEditingController _rentController;
  String? _rentError;

  @override
  void initState() {
    super.initState();
    _rentController = TextEditingController(
      text: widget.currentRent == null
          ? ''
          : widget.currentRent!.round().toString(),
    );
  }

  @override
  void dispose() {
    _rentController.dispose();
    super.dispose();
  }

  void _saveRent() {
    final rent = double.tryParse(_rentController.text.trim());
    if (rent == null || rent <= 0) {
      HapticFeedback.lightImpact();
      setState(() => _rentError = 'Enter a rent greater than zero');
      return;
    }
    Navigator.of(context).pop(BedEditResult.rent(rent));
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Delete ${bedLabelFor(widget.roomNumber, widget.bed.bedNumber)}?',
        ),
        content: const Text(
          'This bed will be removed from the room. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppUIConstants.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.of(context).pop(const BedEditResult.delete());
  }

  @override
  Widget build(BuildContext context) {
    final blocked = widget.deleteBlockedReason;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            Text(
              'Bed ${widget.bed.bedNumber}',
              style: AppUIConstants.headingSm,
            ),
            const SizedBox(height: 4),
            Text(
              'Room ${widget.roomNumber} · ${widget.statusText}',
              style: AppUIConstants.bodySm,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _rentController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7),
              ],
              onChanged: (_) {
                if (_rentError != null) setState(() => _rentError = null);
              },
              decoration: InputDecoration(
                labelText: 'Monthly rent for this bed',
                prefixText: '₹ ',
                errorText: _rentError,
                filled: true,
                fillColor: AppUIConstants.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
                  borderSide: const BorderSide(color: AppUIConstants.border),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saveRent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppUIConstants.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppUIConstants.radiusMd,
                    ),
                  ),
                ),
                child: const Text(
                  'Save Rent',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: blocked == null ? _confirmDelete : null,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Delete Bed'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppUIConstants.error,
                  side: BorderSide(
                    color: blocked == null
                        ? AppUIConstants.error
                        : AppUIConstants.border,
                  ),
                ),
              ),
            ),
            if (blocked != null) ...[
              const SizedBox(height: 8),
              Text(blocked, style: AppUIConstants.caption),
            ],
          ],
        ),
      ),
    );
  }
}
