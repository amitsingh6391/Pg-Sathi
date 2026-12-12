import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/pg_room.dart';
import '../../../../domain/room_setup/room_group.dart';
import '../../../../domain/room_setup/room_group_validator.dart';
import '../../../../domain/room_setup/room_sharing.dart';
import '../../../core/app_ui_constants.dart';
import '../sheet_chrome.dart';
import 'room_setup_widgets.dart';

/// Opens a sheet to change a saved room's number, sharing and rent per bed.
///
/// [takenRoomNumbers] must not include this room's own number. [minBeds] is
/// the highest bed count the room may shrink to, so beds with a tenant stay.
/// Returns the edited [RoomGroup], or null when dismissed.
Future<RoomGroup?> showEditRoomSheet(
  BuildContext context, {
  required PgRoom room,
  required double currentRent,
  required Set<String> takenRoomNumbers,
  required int minBeds,
}) {
  return showModalBottomSheet<RoomGroup>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppUIConstants.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _EditRoomSheet(
      room: room,
      currentRent: currentRent,
      takenRoomNumbers: takenRoomNumbers,
      minBeds: minBeds,
    ),
  );
}

class _EditRoomSheet extends StatefulWidget {
  const _EditRoomSheet({
    required this.room,
    required this.currentRent,
    required this.takenRoomNumbers,
    required this.minBeds,
  });

  final PgRoom room;
  final double currentRent;
  final Set<String> takenRoomNumbers;
  final int minBeds;

  @override
  State<_EditRoomSheet> createState() => _EditRoomSheetState();
}

class _EditRoomSheetState extends State<_EditRoomSheet> {
  late final TextEditingController _numberController;
  late final TextEditingController _customNameController;
  late final TextEditingController _bedsController;
  late final TextEditingController _rentController;
  late RoomSharingType? _sharing;
  Map<RoomGroupField, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final sharing = RoomSharing.ofRoom(widget.room);
    _sharing = sharing.type;
    _numberController = TextEditingController(text: widget.room.roomNumber);
    _customNameController = TextEditingController(
      text: sharing.isCustom ? (sharing.customName ?? '') : '',
    );
    _bedsController = TextEditingController(
      text: sharing.isCustom ? '${sharing.bedsPerRoom}' : '',
    );
    _rentController = TextEditingController(
      text: widget.currentRent > 0 ? widget.currentRent.round().toString() : '',
    );
  }

  @override
  void dispose() {
    _numberController.dispose();
    _customNameController.dispose();
    _bedsController.dispose();
    _rentController.dispose();
    super.dispose();
  }

  void _clearError(RoomGroupField field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors = Map.of(_errors)..remove(field));
    }
  }

  void _save() {
    final validation = RoomGroupValidator.validate(
      draft: RoomGroupDraft(
        roomNumbersInput: _numberController.text,
        sharingType: _sharing,
        customName: _customNameController.text,
        bedsPerRoomInput: _bedsController.text,
        rentInput: _rentController.text,
      ),
      groupId: widget.room.id,
      takenRoomNumbers: widget.takenRoomNumbers,
    );

    final errors = Map<RoomGroupField, String>.of(validation.errors);
    final group = validation.group;
    if (group != null && group.roomNumbers.length != 1) {
      errors[RoomGroupField.roomNumbers] = 'Edit one room at a time';
    }
    if (group != null && group.sharing.bedsPerRoom < widget.minBeds) {
      errors[RoomGroupField.bedsPerRoom] =
          'Beds with a tenant cannot be removed. Keep at least '
          '${widget.minBeds} beds.';
    }

    if (errors.isNotEmpty || group == null) {
      HapticFeedback.lightImpact();
      setState(() => _errors = errors);
      return;
    }
    Navigator.of(context).pop(group);
  }

  @override
  Widget build(BuildContext context) {
    final rentPresets = <int>{
      5000,
      6000,
      7000,
      8000,
      10000,
      12000,
      if (widget.currentRent > 0) widget.currentRent.round(),
    }.toList()..sort();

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
            Text('Edit room', style: AppUIConstants.headingSm),
            const SizedBox(height: 4),
            Text(
              'Changing the sharing type adds or removes beds. Beds with a '
              'tenant cannot be removed.',
              style: AppUIConstants.bodySm,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _numberController,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => _clearError(RoomGroupField.roomNumbers),
              decoration: _decoration(
                label: 'Room number',
                error: _errors[RoomGroupField.roomNumbers],
              ),
            ),
            const SizedBox(height: 16),
            Text('Sharing type', style: AppUIConstants.labelMd),
            const SizedBox(height: 8),
            SharingTypeSelector(
              selected: _sharing,
              onChanged: (type) => setState(() {
                _sharing = type;
                _errors.remove(RoomGroupField.sharingType);
              }),
            ),
            if (_sharing == RoomSharingType.custom) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _customNameController,
                      textCapitalization: TextCapitalization.words,
                      maxLength: RoomSharing.maxCustomNameLength,
                      onChanged: (_) => _clearError(RoomGroupField.customName),
                      decoration: _decoration(
                        label: 'Sharing name',
                        error: _errors[RoomGroupField.customName],
                        counter: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _bedsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      onChanged: (_) => _clearError(RoomGroupField.bedsPerRoom),
                      decoration: _decoration(
                        label: 'Beds per room',
                        error: _errors[RoomGroupField.bedsPerRoom],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (_errors[RoomGroupField.bedsPerRoom] != null &&
                _sharing != RoomSharingType.custom)
              _errorText(_errors[RoomGroupField.bedsPerRoom]!),
            const SizedBox(height: 16),
            TextField(
              controller: _rentController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7),
              ],
              onChanged: (_) {
                _clearError(RoomGroupField.rent);
                setState(() {});
              },
              decoration: _decoration(
                label: 'Monthly rent per bed',
                prefixText: '₹ ',
                error: _errors[RoomGroupField.rent],
              ),
            ),
            const SizedBox(height: 10),
            RentPresets(
              amounts: rentPresets,
              selected: int.tryParse(_rentController.text),
              onSelected: (amount) {
                _rentController.text = '$amount';
                _clearError(RoomGroupField.rent);
                setState(() {});
              },
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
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
                  'Save Room',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorText(String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, color: AppUIConstants.error),
    ),
  );

  InputDecoration _decoration({
    required String label,
    String? error,
    String? prefixText,
    bool counter = true,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
      borderSide: const BorderSide(color: AppUIConstants.border),
    );
    return InputDecoration(
      labelText: label,
      errorText: error,
      prefixText: prefixText,
      counterText: counter ? null : '',
      filled: true,
      fillColor: AppUIConstants.surface,
      border: border,
      enabledBorder: border,
    );
  }
}
