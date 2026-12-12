import '../../presentation/owner/models/import_row_data.dart';

/// Validates import rows for business rules before bulk import.
///
/// Business rules validated:
/// - Required fields (name, phone, room, bed)
/// - Phone number format
/// - Date validity (end after start)
/// - Amount validity
/// - Overlapping stays on the same bed within the import batch
class ImportValidator {
  List<ImportRowData> validate(List<ImportRowData> rows) {
    final validatedRows = <ImportRowData>[];
    final bedRows = <String, List<ImportRowData>>{};

    for (final row in rows) {
      bedRows.putIfAbsent(_bedKey(row), () => []).add(row);
    }

    for (final row in rows) {
      final errors = <String>[];

      if (row.studentName.isEmpty) {
        errors.add('Student name is required');
      }

      if (row.phone.isEmpty) {
        errors.add('Phone number is required');
      } else if (!_isValidPhone(row.phone)) {
        errors.add('Invalid phone number format');
      }

      if (row.roomNumber.trim().isEmpty) {
        errors.add('Room number is required');
      }

      if (row.bedNumber.trim().isEmpty) {
        errors.add('Bed number is required');
      }

      if (row.endDate.isBefore(row.startDate)) {
        errors.add('End date must be after start date');
      }

      if (row.amount <= 0) {
        errors.add('Amount must be greater than 0');
      }

      final sameBed = bedRows[_bedKey(row)] ?? const <ImportRowData>[];
      final overlapping = sameBed
          .where(
            (other) =>
                other.rowIndex != row.rowIndex &&
                row.startDate.isBefore(other.endDate) &&
                row.endDate.isAfter(other.startDate),
          )
          .map((other) => other.rowIndex)
          .toList();

      if (overlapping.isNotEmpty) {
        errors.add(
          'Date overlaps with another membership on the same bed in rows: '
          '${[row.rowIndex, ...overlapping].join(', ')}',
        );
      }

      validatedRows.add(row.copyWith(validationErrors: errors));
    }

    return validatedRows;
  }

  /// Bed identity inside the import batch: room number + bed number.
  String _bedKey(ImportRowData row) =>
      '${row.roomNumber.trim().toUpperCase()}|${row.bedNumber.trim().toUpperCase()}';

  bool _isValidPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
    return digits.length >= 10 && digits.length <= 13;
  }
}
