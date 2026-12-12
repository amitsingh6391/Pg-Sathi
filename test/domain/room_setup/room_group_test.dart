import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/domain/room_setup/room_group.dart';
import 'package:pg_manager/domain/room_setup/room_sharing.dart';

RoomGroup _group({
  required List<String> rooms,
  required RoomSharing sharing,
  required double rent,
}) => RoomGroup(
  id: rooms.join(','),
  roomNumbers: rooms,
  sharing: sharing,
  rentPerBed: rent,
);

void main() {
  final double2 = RoomSharing.standard(RoomSharingType.double);
  final five = RoomSharing(
    type: RoomSharingType.custom,
    bedsPerRoom: 5,
    customName: 'Five Sharing',
  );

  group('RoomGroup totals', () {
    test('room count, bed count and potential rent', () {
      final group = _group(rooms: ['101', '105'], sharing: double2, rent: 8000);
      expect(group.roomCount, 2);
      expect(group.bedCount, 4);
      expect(group.potentialMonthlyRent, 32000);
    });

    test('custom sharing uses the actual bed count', () {
      final group = _group(rooms: ['106', '107'], sharing: five, rent: 6000);
      expect(group.bedCount, 10);
      expect(group.potentialMonthlyRent, 60000);
    });
  });

  group('RoomSetupSummary', () {
    test('sums groups into totals', () {
      final summary = RoomSetupSummary.fromGroups([
        _group(rooms: ['101', '105'], sharing: double2, rent: 8000),
        _group(
          rooms: ['102', '103'],
          sharing: RoomSharing.standard(RoomSharingType.triple),
          rent: 7000,
        ),
        _group(
          rooms: ['104'],
          sharing: RoomSharing.standard(RoomSharingType.single),
          rent: 12000,
        ),
        _group(rooms: ['106', '107'], sharing: five, rent: 6000),
      ]);

      expect(summary.groupCount, 4);
      expect(summary.roomCount, 7);
      // 4 + 6 + 1 + 10
      expect(summary.bedCount, 21);
      // 32000 + 42000 + 12000 + 60000
      expect(summary.potentialMonthlyRent, 146000);
    });

    test('is all zero with no groups', () {
      final summary = RoomSetupSummary.fromGroups(const []);
      expect(summary.groupCount, 0);
      expect(summary.roomCount, 0);
      expect(summary.bedCount, 0);
      expect(summary.potentialMonthlyRent, 0);
    });
  });
}
