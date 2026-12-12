import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../domain/usecases/get_occupied_beds.dart';

/// Generates an Excel workbook from occupied bed data for audit submission.
class MemberExportService {
  const MemberExportService();

  static final _dateFormat = DateFormat('dd/MM/yyyy');

  /// Builds an .xlsx file containing all member data from [residents].
  /// Columns: S.No, Student Name, Phone, Plan, Start Date, End Date,
  /// Room & Bed, Monthly Rent, Status
  Uint8List generateMemberExcel({
    required List<OccupiedBedInfo> residents,
    required String libraryName,
  }) {
    final excel = Excel.createExcel();
    // Remove default sheet
    excel.delete('Sheet1');

    final sheet = excel['Members'];

    // Header row styling
    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1565C0'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );

    final headers = [
      'S.No',
      'Student Name',
      'Phone Number',
      'Plan Type',
      'Start Date',
      'End Date',
      'Room & Bed',
      'Monthly Rent',
      'Status',
    ];

    // Write headers
    for (int col = 0; col < headers.length; col++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[col]);
      cell.cellStyle = headerStyle;
    }

    // Set column widths
    sheet.setColumnWidth(0, 6); // S.No
    sheet.setColumnWidth(1, 24); // Student Name
    sheet.setColumnWidth(2, 16); // Phone
    sheet.setColumnWidth(3, 14); // Plan
    sheet.setColumnWidth(4, 14); // Start Date
    sheet.setColumnWidth(5, 14); // End Date
    sheet.setColumnWidth(6, 18); // Room & Bed
    sheet.setColumnWidth(7, 14); // Monthly Rent
    sheet.setColumnWidth(8, 14); // Status

    // Alternating row styles
    final evenRowStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#E3F2FD'),
      horizontalAlign: HorizontalAlign.Center,
    );
    final oddRowStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#FFFFFF'),
      horizontalAlign: HorizontalAlign.Center,
    );
    final nameStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#E3F2FD'),
      horizontalAlign: HorizontalAlign.Left,
    );
    final nameOddStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#FFFFFF'),
      horizontalAlign: HorizontalAlign.Left,
    );

    for (int i = 0; i < residents.length; i++) {
      final resident = residents[i];
      final rowIndex = i + 1;
      final isEven = i % 2 == 0;
      final baseStyle = isEven ? evenRowStyle : oddRowStyle;
      final nStyle = isEven ? nameStyle : nameOddStyle;

      final membership = resident.membership;
      final statusLabel = _statusLabel(resident);

      void writeCell(int col, CellValue value, [CellStyle? style]) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIndex),
        );
        cell.value = value;
        cell.cellStyle = style ?? baseStyle;
      }

      writeCell(0, IntCellValue(i + 1));
      writeCell(1, TextCellValue(resident.displayName), nStyle);
      writeCell(
        2,
        TextCellValue(
          _formatPhone(resident.studentPhone ?? membership.phoneNumber),
        ),
      );
      writeCell(3, TextCellValue(membership.planDisplayLabel));
      writeCell(4, TextCellValue(_dateFormat.format(membership.startDate)));
      writeCell(5, TextCellValue(_dateFormat.format(membership.endDate)));
      writeCell(6, TextCellValue(resident.bedLabel));
      writeCell(
        7,
        TextCellValue(
          membership.monthlyRent == null
              ? '-'
              : membership.monthlyRent!.toStringAsFixed(0),
        ),
      );
      writeCell(8, TextCellValue(statusLabel));
    }

    // Title row at the very top — insert above headers
    // Note: excel package doesn't support row insertion, so we keep header at row 0
    // and write a metadata footer instead.

    final fileBytes = excel.encode();
    return Uint8List.fromList(fileBytes!);
  }

  String _formatPhone(String phone) {
    // Display as +91 XXXXX XXXXX for readability
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      final local = digits.substring(2);
      return '+91 ${local.substring(0, 5)} ${local.substring(5)}';
    }
    if (digits.length == 10) {
      return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
    }
    return phone;
  }

  String _statusLabel(OccupiedBedInfo resident) {
    if (resident.isExpired) return 'Expired';
    if (resident.isReserved) return 'Pending';
    if (resident.membership.hasPartialPayment) return 'Partial';
    return 'Active';
  }
}
