import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/revenue_stats.dart';

/// Builds an Excel workbook of the admin revenue analytics.
class AdminRevenueExportService {
  const AdminRevenueExportService();

  Uint8List generate({
    required RevenueStats stats,
    required UpcomingRenewals upcoming,
    required List<FailedRenewal> lapsed,
    required DateTime generatedAt,
  }) {
    final excel = Excel.createExcel();
    excel.delete('Sheet1');

    _summarySheet(excel['Summary'], stats, upcoming, generatedAt);
    _monthlySheet(excel['Monthly Revenue'], stats);
    _plansSheet(excel['Plans'], stats);
    _renewalsSheet(excel['Upcoming Renewals'], upcoming);
    _lapsedSheet(excel['Lapsed'], lapsed);

    return Uint8List.fromList(excel.encode()!);
  }

  static final _monthFormat = DateFormat('MMM yyyy');
  static final _dateFormat = DateFormat('dd/MM/yyyy');

  static final _headerStyle = CellStyle(
    bold: true,
    backgroundColorHex: ExcelColor.fromHexString('#1E3A5F'),
    fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
  );

  void _header(Sheet sheet, List<String> columns) {
    sheet.appendRow([for (final c in columns) TextCellValue(c)]);
    for (var i = 0; i < columns.length; i++) {
      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
              .cellStyle =
          _headerStyle;
    }
  }

  void _summarySheet(
    Sheet sheet,
    RevenueStats stats,
    UpcomingRenewals upcoming,
    DateTime generatedAt,
  ) {
    _header(sheet, ['Metric', 'Value']);
    void row(String label, num value) => sheet.appendRow([
      TextCellValue(label),
      value is int ? IntCellValue(value) : DoubleCellValue(value.toDouble()),
    ]);

    sheet.appendRow([
      TextCellValue('Generated'),
      TextCellValue(_dateFormat.format(generatedAt)),
    ]);
    row('Total revenue (all sources)', stats.combinedLifetimeRevenue);
    row('Revenue today', stats.combinedTodayRevenue);
    row('Revenue last 7 days', stats.combinedWeekRevenue);
    row('Revenue this month', stats.combinedMonthRevenue);
    row('Subscription revenue (lifetime)', stats.lifetimeRevenue);
    row('WhatsApp revenue (lifetime)', stats.whatsAppRevenue.lifetimeRevenue);
    row('Net MRR', stats.mrr);
    row('List MRR', stats.listPriceMrr);
    row('ARR (net MRR x 12)', stats.mrr * 12);
    row('Active paying owners', stats.activeSubscriptions);
    row('Paying owners (ever)', stats.paidLibraries);
    row('Churned owners', stats.churnedLibraries);
    row('Owners on free trial', stats.freeTrialLibraries);
    row('Renewals due in 30 days', upcoming.totalCount);
    row('Renewal value due in 30 days', upcoming.totalRevenue);
  }

  void _monthlySheet(Sheet sheet, RevenueStats stats) {
    _header(sheet, ['Month', 'Subscription', 'WhatsApp', 'Total']);
    for (final m in stats.monthlyBySource) {
      sheet.appendRow([
        TextCellValue(_monthFormat.format(m.date)),
        DoubleCellValue(m.subscription),
        DoubleCellValue(m.whatsApp),
        DoubleCellValue(m.total),
      ]);
    }
  }

  void _plansSheet(Sheet sheet, RevenueStats stats) {
    _header(sheet, ['Plan', 'Payments', 'Revenue']);
    for (final p in stats.planWiseBreakdown) {
      sheet.appendRow([
        TextCellValue(p.planName),
        IntCellValue(p.subscriptionCount),
        DoubleCellValue(p.revenue),
      ]);
    }
    sheet.appendRow([TextCellValue('')]);
    sheet.appendRow([
      TextCellValue('Seat size'),
      TextCellValue('Active owners'),
      TextCellValue('Amount'),
    ]);
    for (final s in stats.seatSlabBreakdown) {
      sheet.appendRow([
        TextCellValue(s.slabLabel),
        IntCellValue(s.libraryCount),
        DoubleCellValue(s.revenue),
      ]);
    }
  }

  void _renewalsSheet(Sheet sheet, UpcomingRenewals upcoming) {
    _header(sheet, [
      'Owner',
      'Library',
      'Phone',
      'Ends on',
      'Amount',
      'Inactive library',
    ]);
    for (final r in [
      ...upcoming.next7Days,
      ...upcoming.next15Days,
      ...upcoming.next30Days,
    ]) {
      sheet.appendRow([
        TextCellValue(r.ownerName),
        TextCellValue(r.libraryName),
        TextCellValue(r.ownerPhone),
        TextCellValue(_dateFormat.format(r.renewalDate)),
        DoubleCellValue(r.renewalAmount),
        TextCellValue(r.isAtRisk ? 'Yes' : 'No'),
      ]);
    }
  }

  void _lapsedSheet(Sheet sheet, List<FailedRenewal> lapsed) {
    _header(sheet, [
      'Owner',
      'Library',
      'Phone',
      'Expired on',
      'Days since expiry',
      'Last amount',
    ]);
    for (final r in lapsed) {
      sheet.appendRow([
        TextCellValue(r.ownerName),
        TextCellValue(r.libraryName),
        TextCellValue(r.ownerPhone),
        TextCellValue(_dateFormat.format(r.expiredDate)),
        IntCellValue(r.daysSinceExpiry),
        DoubleCellValue(r.missedAmount),
      ]);
    }
  }
}
