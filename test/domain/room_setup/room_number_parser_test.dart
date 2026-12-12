import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/domain/room_setup/room_number_parser.dart';

void main() {
  group('RoomNumberParser.parse', () {
    test('parses comma-separated, non-contiguous room numbers', () {
      final result = RoomNumberParser.parse('101, 105, 108');
      expect(result.isValid, isTrue);
      expect(result.roomNumbers, ['101', '105', '108']);
    });

    test('trims spaces and upper-cases letters', () {
      final result = RoomNumberParser.parse('  g01 ,  b-2  ');
      expect(result.roomNumbers, ['G01', 'B-2']);
    });

    test('allows a single trailing comma', () {
      final result = RoomNumberParser.parse('101, 102,');
      expect(result.isValid, isTrue);
      expect(result.roomNumbers, ['101', '102']);
    });

    test('rejects empty input', () {
      final result = RoomNumberParser.parse('   ');
      expect(result.isValid, isFalse);
      expect(result.errors, ['Enter at least one room number']);
    });

    test('rejects an empty entry between commas', () {
      final result = RoomNumberParser.parse('101,,102');
      expect(result.isValid, isFalse);
      expect(result.errors.single, contains('extra comma'));
    });

    test('reports a room number listed twice, once', () {
      final result = RoomNumberParser.parse('101, 102, 101, 101');
      expect(result.errors, ['Room 101 is listed more than once']);
      expect(result.roomNumbers, ['101', '102']);
    });

    test('treats 101 and " 101 " as the same room', () {
      final result = RoomNumberParser.parse('101,  101 ');
      expect(result.errors, ['Room 101 is listed more than once']);
    });

    test('rejects invalid characters', () {
      final result = RoomNumberParser.parse('10 1');
      expect(result.isValid, isFalse);
      expect(result.errors.single, contains('invalid characters'));
    });

    test('expands a numeric range', () {
      final result = RoomNumberParser.parse('101-104');
      expect(result.isValid, isTrue);
      expect(result.roomNumbers, ['101', '102', '103', '104']);
    });

    test('mixes ranges with single numbers and skips repeats', () {
      final result = RoomNumberParser.parse('101-103, 105, 102-104');
      expect(result.roomNumbers, ['101', '102', '103', '105', '104']);
      expect(result.errors, [
        'Room 102 is listed more than once',
        'Room 103 is listed more than once',
      ]);
    });

    test('keeps letter room numbers with a hyphen as single numbers', () {
      final result = RoomNumberParser.parse('G-2');
      expect(result.isValid, isTrue);
      expect(result.roomNumbers, ['G-2']);
    });

    test('rejects a backwards range', () {
      final result = RoomNumberParser.parse('110-101');
      expect(result.isValid, isFalse);
      expect(result.errors.single, contains('goes backwards'));
    });

    test('rejects a range larger than the limit', () {
      final result = RoomNumberParser.parse('100-300');
      expect(result.isValid, isFalse);
      expect(result.errors.single, contains('at most'));
    });

    test('rejects room numbers longer than the maximum length', () {
      final result = RoomNumberParser.parse('A' * 13);
      expect(result.isValid, isFalse);
      expect(result.errors.single, contains('too long'));
    });
  });
}
