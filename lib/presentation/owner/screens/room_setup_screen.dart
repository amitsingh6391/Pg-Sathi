import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/library.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';
import '../../../domain/room_setup/room_group.dart';
import '../../../domain/room_setup/room_group_validator.dart';
import '../../../domain/room_setup/room_number_parser.dart';
import '../../../domain/room_setup/room_sharing.dart';
import '../../core/app_ui_constants.dart';
import '../../core/widgets/premium_kit.dart';
import '../cubit/room_setup_cubit.dart';
import '../cubit/room_setup_state.dart';
import '../widgets/room_setup/bed_actions_sheet.dart';
import '../widgets/room_setup/edit_room_sheet.dart';
import '../widgets/room_setup/quick_fill_sheet.dart';
import '../widgets/room_setup/room_setup_widgets.dart';
import 'room_setup_review_screen.dart';

/// Owner enters room numbers, a sharing type and rent per bed, and adds them
/// as room groups. Nothing is saved until the owner confirms on the review
/// screen.
class RoomSetupScreen extends StatefulWidget {
  const RoomSetupScreen({super.key, required this.library});

  final Library library;

  @override
  State<RoomSetupScreen> createState() => _RoomSetupScreenState();
}

class _RoomSetupScreenState extends State<RoomSetupScreen> {
  final _roomNumbersController = TextEditingController();
  final _customNameController = TextEditingController();
  final _bedsController = TextEditingController();
  final _rentController = TextEditingController();
  final _formKey = GlobalKey();

  RoomSharingType? _sharing;
  _SetupTab _tab = _SetupTab.saved;
  Map<RoomGroupField, String> _errors = {};

  @override
  void dispose() {
    _roomNumbersController.dispose();
    _customNameController.dispose();
    _bedsController.dispose();
    _rentController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _roomNumbersController.clear();
    _customNameController.clear();
    _bedsController.clear();
    _rentController.clear();
    setState(() {
      _sharing = null;
      _errors = {};
    });
  }

  void _startEditing(RoomGroup group) {
    context.read<RoomSetupCubit>().startEditing(group.id);
    final sharing = group.sharing;
    _roomNumbersController.text = group.roomNumbers.join(', ');
    _customNameController.text = sharing.isCustom
        ? (sharing.customName ?? '')
        : '';
    _bedsController.text = sharing.isCustom ? '${sharing.bedsPerRoom}' : '';
    _rentController.text = group.rentPerBed.round().toString();
    setState(() {
      _sharing = sharing.type;
      _errors = {};
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _formKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  /// Room numbers currently typed in the form, as parsed (ranges expanded).
  List<String> get _typedRoomNumbers =>
      RoomNumberParser.parse(_roomNumbersController.text).roomNumbers;

  void _onRoomNumbersChanged() {
    _clearError(RoomGroupField.roomNumbers);
    setState(() {});
  }

  /// Adds generated rooms to the list. Numbers already in the PG or already in
  /// the list are skipped and counted, so nothing is listed twice.
  Future<void> _quickFill(RoomSetupState state) async {
    final generated = await showQuickFillSheet(context);
    if (generated == null || !mounted) return;

    final taken = state.takenRoomNumbersExcept(state.editingGroupId);
    final merged = [..._typedRoomNumbers];
    var added = 0;
    var skippedTaken = 0;
    for (final number in generated) {
      if (taken.contains(RoomNumberParser.normalize(number))) {
        skippedTaken++;
      } else if (!merged.contains(number)) {
        merged.add(number);
        added++;
      }
    }

    _roomNumbersController.text = merged.join(', ');
    _clearError(RoomGroupField.roomNumbers);
    setState(() {});
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          skippedTaken > 0
              ? 'Added $added rooms. $skippedTaken already exist and were skipped.'
              : 'Added $added rooms. Tap × on any room to remove it.',
        ),
      ),
    );
  }

  void _removeRoomNumber(String number) {
    final remaining = _typedRoomNumbers.where((n) => n != number).toList();
    _roomNumbersController.text = remaining.join(', ');
    _clearError(RoomGroupField.roomNumbers);
    setState(() {});
  }

  void _cancelEditing() {
    context.read<RoomSetupCubit>().cancelEditing();
    _resetForm();
  }

  void _saveGroup(RoomSetupState state) {
    final editing = state.editingGroup;
    final validation = RoomGroupValidator.validate(
      draft: RoomGroupDraft(
        roomNumbersInput: _roomNumbersController.text,
        sharingType: _sharing,
        customName: _customNameController.text,
        bedsPerRoomInput: _bedsController.text,
        rentInput: _rentController.text,
      ),
      groupId: editing?.id ?? _newGroupId(),
      takenRoomNumbers: state.takenRoomNumbersExcept(editing?.id),
    );

    if (!validation.isValid) {
      HapticFeedback.lightImpact();
      setState(() => _errors = validation.errors);
      return;
    }

    final cubit = context.read<RoomSetupCubit>();
    final group = validation.group!;
    if (editing != null) {
      cubit.updateGroup(group);
    } else {
      cubit.addGroup(group);
    }
    HapticFeedback.selectionClick();
    _resetForm();
  }

  Future<void> _confirmDelete(RoomSetupState state, RoomGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this room group?'),
        content: Text(
          'Rooms ${group.roomNumbers.join(', ')} will be removed from this setup. '
          'Other groups are not affected.',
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

    if (state.editingGroupId == group.id) _resetForm();
    context.read<RoomSetupCubit>().deleteGroup(group.id);
  }

  /// Opens the edit sheet for a saved room and saves the change through the
  /// cubit. Refused up front when the room has tenants that would be dropped.
  Future<void> _editRoom(RoomSetupState state, PgRoom room) async {
    final beds = state.savedBedsOf(room.id);
    final rents = beds.map((b) => b.monthlyRent).whereType<double>();
    final group = await showEditRoomSheet(
      context,
      room: room,
      currentRent: rents.isEmpty ? 0 : rents.reduce((a, b) => a < b ? a : b),
      takenRoomNumbers: state.takenRoomNumbersExcept(null).difference({
        RoomNumberParser.normalize(room.roomNumber),
      }),
      minBeds: _highestHeldBedNumber(state, room),
    );
    if (group == null || !mounted) return;
    context.read<RoomSetupCubit>().editRoom(room.id, group);
  }

  Future<void> _deleteRoom(RoomSetupState state, PgRoom room) async {
    final held = state
        .savedBedsOf(room.id)
        .where((b) => state.isBedHeld(b.id))
        .length;
    if (held > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Room ${room.roomNumber} has $held '
            '${held == 1 ? 'tenant' : 'tenants'}. Move or end their stay first.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete Room ${room.roomNumber}?'),
        content: const Text(
          'The room and all its beds will be removed. This cannot be undone.',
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
    context.read<RoomSetupCubit>().removeRoom(room.id);
  }

  /// Opens bed actions: change this bed's rent, or delete it when allowed.
  Future<void> _openBed(RoomSetupState state, PgRoom room, PgBed bed) async {
    final beds = state.savedBedsOf(room.id);
    final String? blocked;
    if (state.isBedHeld(bed.id)) {
      blocked = 'This bed has a tenant. Move or end their stay first.';
    } else if (beds.length <= 1) {
      blocked = 'This is the only bed. Delete the room instead.';
    } else {
      blocked = null;
    }

    final result = await showBedActionsSheet(
      context,
      bed: bed,
      roomNumber: room.roomNumber,
      statusText: state.bedStatusText(bed.id),
      currentRent: bed.monthlyRent,
      deleteBlockedReason: blocked,
    );
    if (result == null || !mounted) return;

    final cubit = context.read<RoomSetupCubit>();
    if (result.deleteBed) {
      cubit.removeBed(bed.id);
    } else if (result.monthlyRent != null) {
      cubit.changeBedRent(bed.id, result.monthlyRent!);
    }
  }

  /// Bed numbers run 1..N, so the highest held number is the fewest beds the
  /// room can shrink to.
  static int _highestHeldBedNumber(RoomSetupState state, PgRoom room) {
    var highest = 0;
    for (final bed in state.savedBedsOf(room.id)) {
      if (!state.isBedHeld(bed.id)) continue;
      final number = int.tryParse(bed.bedNumber) ?? 0;
      if (number > highest) highest = number;
    }
    return highest;
  }

  void _showNotice(BuildContext context, RoomSetupNotice notice) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(notice.message),
        backgroundColor: notice.isError ? AppUIConstants.error : null,
      ),
    );
  }

  void _openReview() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<RoomSetupCubit>(),
          child: RoomSetupReviewScreen(library: widget.library),
        ),
      ),
    );
  }

  static String _newGroupId() =>
      'group-${DateTime.now().microsecondsSinceEpoch}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppUIConstants.background,
      appBar: AppBar(title: const Text('Set Up Your Rooms')),
      body: BlocListener<RoomSetupCubit, RoomSetupState>(
        listenWhen: (previous, current) =>
            current.notice != null &&
            !identical(previous.notice, current.notice),
        listener: (context, state) => _showNotice(context, state.notice!),
        child: BlocBuilder<RoomSetupCubit, RoomSetupState>(
          builder: (context, state) {
            if (state.isLoading || state.status == RoomSetupStatus.initial) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == RoomSetupStatus.error && !state.hasGroups) {
              return _LoadError(
                message: state.failure?.message ?? 'Could not load your rooms.',
                onRetry: () =>
                    context.read<RoomSetupCubit>().load(widget.library.id),
              );
            }
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: _buildContent(context, state),
                  ),
                ),
                _buildBottomBar(context, state),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Saved rooms show by default when the PG already has rooms; a room
  /// setup with none saved goes straight to the add form.
  bool _showSaved(RoomSetupState state) =>
      state.hasSavedRooms && _tab == _SetupTab.saved;

  Widget _buildContent(BuildContext context, RoomSetupState state) {
    final editing = state.editingGroup;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Set Up Your Rooms', style: AppUIConstants.headingMd),
        const SizedBox(height: 4),
        Text(
          'Add your rooms and configure sharing details.',
          style: AppUIConstants.bodySm,
        ),
        const SizedBox(height: 16),
        if (state.hasSavedRooms) ...[
          SegmentedButton<_SetupTab>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: _SetupTab.saved,
                icon: const Icon(Icons.meeting_room_rounded, size: 18),
                label: Text('Saved rooms (${state.savedRooms.length})'),
              ),
              const ButtonSegment(
                value: _SetupTab.add,
                icon: Icon(Icons.add_rounded, size: 18),
                label: Text('Add rooms'),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (selection) =>
                setState(() => _tab = selection.first),
          ),
          const SizedBox(height: 16),
        ],
        if (_showSaved(state)) ...[
          _SavedRoomsList(
            state: state,
            onEdit: (room) => _editRoom(state, room),
            onDelete: (room) => _deleteRoom(state, room),
            onBedTap: (room, bed) => _openBed(state, room, bed),
            onAdd: () => setState(() => _tab = _SetupTab.add),
          ),
        ] else ...[
          Container(
            key: _formKey,
            child: PremiumCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(
                    editing != null
                        ? 'Editing group'
                        : state.hasSavedRooms
                        ? 'Add more rooms'
                        : 'Room group',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _roomNumbersController,
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (_) => _onRoomNumbersChanged(),
                          decoration: _inputDecoration(
                            label: 'Room numbers',
                            hint: 'e.g. 101-110, 201',
                            helper: 'Commas or a range like 101-110',
                            error: _errors[RoomGroupField.roomNumbers],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: OutlinedButton.icon(
                          onPressed: () => _quickFill(state),
                          icon: const Icon(Icons.bolt_rounded, size: 18),
                          label: const Text('Quick fill'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppUIConstants.primary,
                            side: const BorderSide(
                              color: AppUIConstants.border,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_typedRoomNumbers.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${_typedRoomNumbers.length} '
                      '${_typedRoomNumbers.length == 1 ? 'room' : 'rooms'} · tap × to remove',
                      style: AppUIConstants.caption,
                    ),
                    const SizedBox(height: 6),
                    RoomNumberChips(
                      roomNumbers: _typedRoomNumbers,
                      onRemove: _removeRoomNumber,
                    ),
                  ],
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
                  if (_errors[RoomGroupField.sharingType] != null)
                    _errorText(_errors[RoomGroupField.sharingType]!),
                  if (_sharing == RoomSharingType.custom) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _customNameController,
                            textCapitalization: TextCapitalization.words,
                            maxLength: RoomSharing.maxCustomNameLength,
                            onChanged: (_) =>
                                _clearError(RoomGroupField.customName),
                            decoration: _inputDecoration(
                              label: 'Sharing name',
                              hint: 'e.g. Five Sharing',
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
                            onChanged: (_) {
                              _clearError(RoomGroupField.bedsPerRoom);
                              setState(() {});
                            },
                            decoration: _inputDecoration(
                              label: 'Beds per room',
                              hint: '5',
                              error: _errors[RoomGroupField.bedsPerRoom],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else if (_sharing != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${_sharing!.standardBedCount} beds per room, set automatically.',
                      style: AppUIConstants.caption,
                    ),
                  ],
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
                    decoration: _inputDecoration(
                      label: 'Monthly rent per bed',
                      hint: '8000',
                      prefixText: '₹ ',
                      error: _errors[RoomGroupField.rent],
                    ),
                  ),
                  const SizedBox(height: 10),
                  RentPresets(
                    amounts: const [5000, 6000, 7000, 8000, 10000, 12000],
                    selected: int.tryParse(_rentController.text),
                    onSelected: (amount) {
                      _rentController.text = '$amount';
                      _clearError(RoomGroupField.rent);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 16),
                  GroupPreviewLine(
                    rooms: _typedRoomNumbers.length,
                    bedsPerRoom: _sharing == null
                        ? null
                        : (_sharing!.standardBedCount ??
                              int.tryParse(_bedsController.text)),
                    rent: double.tryParse(_rentController.text),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => _saveGroup(state),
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
                      child: Text(
                        editing == null
                            ? '+ Add This Room Group'
                            : 'Save Group Changes',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (editing != null)
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        onPressed: _cancelEditing,
                        child: const Text('Cancel editing'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          RoomSetupSummaryCard(summary: state.summary),
          const SizedBox(height: 16),
          Text(
            'Room groups${state.hasGroups ? ' (${state.groups.length})' : ''}',
            style: AppUIConstants.labelMd,
          ),
          const SizedBox(height: 8),
          if (!state.hasGroups)
            PremiumCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                state.hasSavedRooms
                    ? 'Nothing new to save yet. Add a group above to extend the PG.'
                    : 'No room groups yet. Add a group above, then add more with a different sharing type or rent.',
                style: AppUIConstants.bodySm,
              ),
            )
          else
            for (var i = 0; i < state.groups.length; i++) ...[
              RoomGroupCard(
                index: i + 1,
                group: state.groups[i],
                isEditing: state.groups[i].id == state.editingGroupId,
                onEdit: () => _startEditing(state.groups[i]),
                onDelete: () => _confirmDelete(state, state.groups[i]),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, RoomSetupState state) {
    final rooms = state.summary.roomCount;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppUIConstants.surface,
        border: Border(top: BorderSide(color: AppUIConstants.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: state.hasGroups && state.editingGroupId == null
                ? _openReview
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppUIConstants.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
              ),
            ),
            child: Text(
              state.hasGroups
                  ? 'Preview Rooms ($rooms ${rooms == 1 ? 'room' : 'rooms'})'
                  : 'Preview Rooms',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  void _clearError(RoomGroupField field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors = Map.of(_errors)..remove(field));
    }
  }

  Widget _sectionTitle(String text) =>
      Text(text, style: AppUIConstants.labelMd);

  Widget _errorText(String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, color: AppUIConstants.error),
    ),
  );

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    String? helper,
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
      hintText: hint,
      helperText: error == null ? helper : null,
      errorText: error,
      prefixText: prefixText,
      counterText: counter ? null : '',
      filled: true,
      fillColor: AppUIConstants.surface,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppUIConstants.primary, width: 1.5),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppUIConstants.bodyMd,
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

enum _SetupTab { saved, add }

/// Every saved room with its beds, shown in full on the Saved rooms tab.
class _SavedRoomsList extends StatelessWidget {
  const _SavedRoomsList({
    required this.state,
    required this.onEdit,
    required this.onDelete,
    required this.onBedTap,
    required this.onAdd,
  });

  final RoomSetupState state;
  final ValueChanged<PgRoom> onEdit;
  final ValueChanged<PgRoom> onDelete;
  final void Function(PgRoom room, PgBed bed) onBedTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final rooms = state.savedRooms.length;
    final beds = state.savedBeds.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$rooms ${rooms == 1 ? 'room' : 'rooms'} · '
          '$beds ${beds == 1 ? 'bed' : 'beds'} saved',
          style: AppUIConstants.bodySm,
        ),
        const SizedBox(height: 12),
        for (final room in state.savedRooms) ...[
          SavedRoomCard(
            room: room,
            beds: state.savedBedsOf(room.id),
            statusOf: state.bedStatusText,
            onEdit: () => onEdit(room),
            onDelete: () => onDelete(room),
            onBedTap: (bed) => onBedTap(room, bed),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add more rooms'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppUIConstants.primary,
              side: const BorderSide(color: AppUIConstants.primary),
            ),
          ),
        ),
      ],
    );
  }
}
