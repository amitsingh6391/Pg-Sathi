import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/domain/room_setup/room_group_validator.dart';
import 'package:pg_manager/domain/room_setup/room_sharing.dart';

void main() {
  RoomGroupValidation validate(
    RoomGroupDraft draft, {
    Set<String> taken = const {},
  }) {
    return RoomGroupValidator.validate(
      draft: draft,
      groupId: 'g1',
      takenRoomNumbers: taken,
    );
  }

  group('standard sharing', () {
    test('maps each sharing type to its fixed bed count', () {
      final expected = {
        RoomSharingType.single: 1,
        RoomSharingType.double: 2,
        RoomSharingType.triple: 3,
        RoomSharingType.quad: 4,
      };
      for (final entry in expected.entries) {
        final result = validate(
          RoomGroupDraft(
            roomNumbersInput: '101',
            sharingType: entry.key,
            rentInput: '8000',
          ),
        );
        expect(result.isValid, isTrue, reason: entry.key.name);
        expect(result.group!.sharing.bedsPerRoom, entry.value);
        expect(result.group!.sharing.isCustom, isFalse);
      }
    });

    test('builds a valid group with rent per bed', () {
      final result = validate(
        const RoomGroupDraft(
          roomNumbersInput: '101, 105',
          sharingType: RoomSharingType.double,
          rentInput: '8000',
        ),
      );
      expect(result.group!.id, 'g1');
      expect(result.group!.roomNumbers, ['101', '105']);
      expect(result.group!.rentPerBed, 8000);
      expect(result.group!.bedCount, 4);
    });
  });

  group('custom sharing', () {
    test('uses the owner-entered bed count and name', () {
      final result = validate(
        const RoomGroupDraft(
          roomNumbersInput: '106, 107',
          sharingType: RoomSharingType.custom,
          customName: ' Five Sharing ',
          bedsPerRoomInput: '5',
          rentInput: '6000',
        ),
      );
      expect(result.isValid, isTrue);
      expect(result.group!.sharing.bedsPerRoom, 5);
      expect(result.group!.sharing.label, 'Five Sharing');
      expect(result.group!.bedCount, 10);
    });

    test('requires a name and a bed count', () {
      final result = validate(
        const RoomGroupDraft(
          roomNumbersInput: '106',
          sharingType: RoomSharingType.custom,
          rentInput: '6000',
        ),
      );
      expect(result.isValid, isFalse);
      expect(result.errors.containsKey(RoomGroupField.customName), isTrue);
      expect(result.errors.containsKey(RoomGroupField.bedsPerRoom), isTrue);
    });

    test('rejects bed counts outside the allowed range', () {
      for (final beds in ['0', '21', 'abc']) {
        final result = validate(
          RoomGroupDraft(
            roomNumbersInput: '106',
            sharingType: RoomSharingType.custom,
            customName: 'Six Sharing',
            bedsPerRoomInput: beds,
            rentInput: '6000',
          ),
        );
        expect(
          result.errors[RoomGroupField.bedsPerRoom],
          isNotNull,
          reason: 'beds "$beds" should be rejected',
        );
      }
    });
  });

  group('validation', () {
    test('rejects room numbers that already exist', () {
      final result = validate(
        const RoomGroupDraft(
          roomNumbersInput: '101, 105',
          sharingType: RoomSharingType.single,
          rentInput: '5000',
        ),
        taken: {'101'},
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors[RoomGroupField.roomNumbers],
        'Room 101 already exists',
      );
    });

    test('requires a sharing type', () {
      final result = validate(
        const RoomGroupDraft(roomNumbersInput: '101', rentInput: '5000'),
      );
      expect(result.errors[RoomGroupField.sharingType], isNotNull);
    });

    test('rent must be greater than zero', () {
      for (final rent in ['', '0', 'abc']) {
        final result = validate(
          RoomGroupDraft(
            roomNumbersInput: '101',
            sharingType: RoomSharingType.single,
            rentInput: rent,
          ),
        );
        expect(
          result.errors[RoomGroupField.rent],
          isNotNull,
          reason: 'rent "$rent" should be rejected',
        );
      }
    });

    test('reports every invalid field together', () {
      final result = validate(const RoomGroupDraft(roomNumbersInput: ''));
      // Custom-only fields are not checked until custom sharing is chosen.
      expect(
        result.errors.keys,
        containsAll([
          RoomGroupField.roomNumbers,
          RoomGroupField.sharingType,
          RoomGroupField.rent,
        ]),
      );
      expect(result.errors.containsKey(RoomGroupField.customName), isFalse);
    });
  });
}
