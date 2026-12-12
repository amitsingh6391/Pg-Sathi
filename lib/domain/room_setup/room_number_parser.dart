import 'package:equatable/equatable.dart';

/// Result of parsing a comma-separated list of room numbers.
class RoomNumberParseResult extends Equatable {
  const RoomNumberParseResult({
    required this.roomNumbers,
    this.errors = const [],
  });

  /// Normalised, de-duplicated room numbers in the order typed.
  final List<String> roomNumbers;
  final List<String> errors;

  bool get isValid => errors.isEmpty;

  @override
  List<Object?> get props => [roomNumbers, errors];
}

/// Parses user input such as "101, 105, 108" or "101-110, 201-210" into
/// room numbers.
///
/// A numeric range such as "101-110" expands to every number in it (max
/// [maxRangeSize] per range). Anything else is a single free-form number, so
/// the owner can enter any mix. Entries are trimmed and upper-cased.
class RoomNumberParser {
  const RoomNumberParser._();

  static const int maxLength = 12;
  static const int maxRangeSize = 100;
  static final RegExp _allowed = RegExp(r'^[A-Z0-9][A-Z0-9\-/]*$');
  static final RegExp _numericRange = RegExp(r'^(\d+)\s*-\s*(\d+)$');

  /// Normalised form used for duplicate checks, e.g. " g01 " -> "G01".
  static String normalize(String roomNumber) => roomNumber.trim().toUpperCase();

  static RoomNumberParseResult parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const RoomNumberParseResult(
        roomNumbers: [],
        errors: ['Enter at least one room number'],
      );
    }

    var parts = trimmed.split(',');
    // A single trailing comma ("101, 102,") is harmless, so drop it.
    if (parts.length > 1 && parts.last.trim().isEmpty) {
      parts = parts.sublist(0, parts.length - 1);
    }

    final errors = <String>[];
    final numbers = <String>[];
    final seen = <String>{};
    final repeated = <String>[];

    for (final part in parts) {
      final value = normalize(part);
      if (value.isEmpty) {
        errors.add('Remove the extra comma. A room number is missing');
        continue;
      }
      final range = _numericRange.firstMatch(value);
      if (range != null) {
        _addRange(range, numbers, seen, repeated, errors);
        continue;
      }
      if (value.length > maxLength) {
        errors.add('"$value" is too long. Use $maxLength characters or fewer');
        continue;
      }
      if (!_allowed.hasMatch(value)) {
        errors.add(
          '"$value" has invalid characters. Use letters, numbers, - or /',
        );
        continue;
      }
      if (!seen.add(value)) {
        if (!repeated.contains(value)) repeated.add(value);
        continue;
      }
      numbers.add(value);
    }

    for (final value in repeated) {
      errors.add('Room $value is listed more than once');
    }

    return RoomNumberParseResult(
      roomNumbers: List.unmodifiable(numbers),
      errors: List.unmodifiable(errors),
    );
  }

  /// Expands "101-110" into 101..110. Reversed ranges and ranges larger than
  /// [maxRangeSize] are reported instead.
  static void _addRange(
    RegExpMatch range,
    List<String> numbers,
    Set<String> seen,
    List<String> repeated,
    List<String> errors,
  ) {
    final from = int.parse(range.group(1)!);
    final to = int.parse(range.group(2)!);
    final text = range.group(0)!;
    if (to < from) {
      errors.add('Range $text goes backwards. Write the smaller number first');
      return;
    }
    final size = to - from + 1;
    if (size > maxRangeSize) {
      errors.add(
        'Range $text has $size rooms. Add at most $maxRangeSize at once',
      );
      return;
    }
    for (var n = from; n <= to; n++) {
      final value = '$n';
      if (value.length > maxLength) {
        errors.add('"$value" is too long. Use $maxLength characters or fewer');
        continue;
      }
      if (!seen.add(value)) {
        if (!repeated.contains(value)) repeated.add(value);
        continue;
      }
      numbers.add(value);
    }
  }
}
