import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/domain/room_setup/room_number_generator.dart';
import 'package:pg_manager/domain/room_setup/room_number_parser.dart';

void main() {
  group('RoomNumberGenerator', () {
    test('sequence counts up from the start', () {
      expect(RoomNumberGenerator.sequence(start: 101, count: 3), [
        '101',
        '102',
        '103',
      ]);
    });

    test('sequence rejects bad inputs', () {
      expect(RoomNumberGenerator.sequence(start: 0, count: 3), isEmpty);
      expect(RoomNumberGenerator.sequence(start: 101, count: 0), isEmpty);
      expect(RoomNumberGenerator.sequence(start: 101, count: 101), isEmpty);
    });

    test('floors number rooms by floor', () {
      expect(RoomNumberGenerator.floors(floorCount: 2, roomsPerFloor: 3), [
        '101',
        '102',
        '103',
        '201',
        '202',
        '203',
      ]);
    });

    test('floors rejects too many rooms', () {
      expect(
        RoomNumberGenerator.floors(floorCount: 5, roomsPerFloor: 30),
        isEmpty,
      );
    });

    test('generated numbers pass the parser', () {
      final numbers = RoomNumberGenerator.floors(
        floorCount: 3,
        roomsPerFloor: 4,
      );
      final parsed = RoomNumberParser.parse(numbers.join(', '));
      expect(parsed.isValid, isTrue);
      expect(parsed.roomNumbers, numbers);
    });
  });
}
