import 'package:material_ui/material_ui.dart';

import '../../../../domain/room_setup/room_number_generator.dart';
import '../../../core/app_ui_constants.dart';
import '../sheet_chrome.dart';

/// Opens the quick-fill sheet. Returns the generated room numbers, or null when
/// the owner closes the sheet without adding anything.
Future<List<String>?> showQuickFillSheet(BuildContext context) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppUIConstants.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _QuickFillSheet(),
  );
}

enum _QuickFillMode { sequence, floors }

class _QuickFillSheet extends StatefulWidget {
  const _QuickFillSheet();

  @override
  State<_QuickFillSheet> createState() => _QuickFillSheetState();
}

class _QuickFillSheetState extends State<_QuickFillSheet> {
  _QuickFillMode _mode = _QuickFillMode.floors;
  final _start = TextEditingController(text: '101');
  final _count = TextEditingController(text: '10');
  final _floors = TextEditingController(text: '2');
  final _perFloor = TextEditingController(text: '10');

  @override
  void dispose() {
    _start.dispose();
    _count.dispose();
    _floors.dispose();
    _perFloor.dispose();
    super.dispose();
  }

  List<String> get _generated {
    if (_mode == _QuickFillMode.sequence) {
      return RoomNumberGenerator.sequence(
        start: int.tryParse(_start.text) ?? 0,
        count: int.tryParse(_count.text) ?? 0,
      );
    }
    return RoomNumberGenerator.floors(
      floorCount: int.tryParse(_floors.text) ?? 0,
      roomsPerFloor: int.tryParse(_perFloor.text) ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final generated = _generated;
    final isFloors = _mode == _QuickFillMode.floors;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              const SizedBox(height: 16),
              Text('Quick fill room numbers', style: AppUIConstants.headingSm),
              const SizedBox(height: 4),
              Text(
                'Generate many rooms at once. You can remove any number '
                'afterwards.',
                style: AppUIConstants.bodySm,
              ),
              const SizedBox(height: 16),
              SegmentedButton<_QuickFillMode>(
                segments: const [
                  ButtonSegment(
                    value: _QuickFillMode.floors,
                    label: Text('Floors'),
                    icon: Icon(Icons.layers_rounded),
                  ),
                  ButtonSegment(
                    value: _QuickFillMode.sequence,
                    label: Text('In a row'),
                    icon: Icon(Icons.format_list_numbered_rounded),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (set) => setState(() => _mode = set.first),
              ),
              const SizedBox(height: 16),
              if (isFloors)
                Row(
                  children: [
                    Expanded(
                      child: _numberField(
                        _floors,
                        'Number of floors',
                        hint: '3',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(
                        _perFloor,
                        'Rooms per floor',
                        hint: '10',
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _numberField(
                        _start,
                        'First room number',
                        hint: '101',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField(_count, 'How many rooms', hint: '20'),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppUIConstants.primarySoft,
                  borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
                ),
                child: Text(
                  generated.isEmpty
                      ? 'Enter numbers up to ${RoomNumberGenerator.maxRooms} rooms.'
                      : '${generated.length} rooms: ${generated.first} to ${generated.last}',
                  style: generated.isEmpty
                      ? const TextStyle(
                          fontSize: 13,
                          color: AppUIConstants.error,
                        )
                      : AppUIConstants.labelMd,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: generated.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(generated),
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
                    generated.isEmpty
                        ? 'Add rooms'
                        : 'Add ${generated.length} rooms',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    required String hint,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
        ),
      ),
    );
  }
}
