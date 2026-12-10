import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/di/injection_container.dart';
import '../../../data/services/admin_revenue_export_service.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/admin_revenue_cubit.dart';

/// Builds the revenue workbook from [state] and opens the share sheet.
Future<void> shareRevenueReport(
  BuildContext context,
  AdminRevenueState state,
) async {
  if (!state.hasData) return;
  final messenger = ScaffoldMessenger.of(context);
  final size = MediaQuery.of(context).size;

  try {
    final now = DateTime.now();
    final bytes = sl<AdminRevenueExportService>().generate(
      stats: state.stats,
      upcoming: state.upcomingRenewals,
      lapsed: state.lapsedRenewals,
      generatedAt: now,
    );

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/Revenue_Analytics_${DateFormat('yyyyMMdd').format(now)}.xlsx',
    );
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            length: await file.length(),
            mimeType:
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ],
        subject: 'Revenue Analytics',
        sharePositionOrigin: Rect.fromLTWH(0, 0, size.width, size.height / 2),
      ),
    );
  } catch (e) {
    debugPrint('Revenue export error: $e');
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Failed to export report'),
        backgroundColor: AppUIConstants.error,
      ),
    );
  }
}
