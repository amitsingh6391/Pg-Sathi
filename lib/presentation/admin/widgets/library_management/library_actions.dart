import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../domain/entities/library_summary.dart';
import '../../../../domain/usecases/send_admin_broadcast_notification.dart';
import '../../../core/app_ui_constants.dart';
import '../../cubit/admin_analytics_cubit.dart';
import '../../cubit/admin_library_management_cubit.dart';
import '../../utils/admin_contact_helper.dart';

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: AppUIConstants.error),
  );
}

Future<void> callLibraryOwner(
  BuildContext context,
  LibrarySummary library,
) async {
  final success = await AdminContactHelper.callOwner(library.ownerPhone);
  if (!success && context.mounted) {
    _showError(context, 'Could not open phone dialer');
  }
}

Future<void> whatsAppLibraryOwner(
  BuildContext context,
  LibrarySummary library,
) async {
  final success = await AdminContactHelper.sendWhatsApp(
    phone: library.ownerPhone,
    message: 'Hello! 👋',
  );
  if (!success && context.mounted) {
    _showError(context, 'Could not open WhatsApp');
  }
}

void showSendNotificationDialog(BuildContext context, LibrarySummary library) {
  showDialog(
    context: context,
    builder: (dialogContext) =>
        _SendNotificationDialog(parentContext: context, library: library),
  );
}

class _SendNotificationDialog extends StatefulWidget {
  const _SendNotificationDialog({
    required this.parentContext,
    required this.library,
  });

  final BuildContext parentContext;
  final LibrarySummary library;

  @override
  State<_SendNotificationDialog> createState() =>
      _SendNotificationDialogState();
}

class _SendNotificationDialogState extends State<_SendNotificationDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parent = widget.parentContext;
    return AlertDialog(
      title: Text('Notify ${widget.library.ownerName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: AppUIConstants.spacingMd),
          TextField(
            controller: _bodyController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Message'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            parent.read<AdminAnalyticsCubit>().sendBroadcast(
              title: _titleController.text,
              body: _bodyController.text,
              audience: BroadcastAudience.selectedLibraries,
              libraryIds: [widget.library.libraryId],
            );
            Navigator.of(context).pop();
            ScaffoldMessenger.of(
              parent,
            ).showSnackBar(const SnackBar(content: Text('Notification sent')));
          },
          child: const Text('Send'),
        ),
      ],
    );
  }
}

void showDeleteLibraryDialog(BuildContext context, LibrarySummary library) {
  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete All Library Data'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            library.libraryName,
            style: AppUIConstants.headingSm.copyWith(
              color: AppUIConstants.primary,
            ),
          ),
          const SizedBox(height: AppUIConstants.spacingMd),
          const Text('This will permanently delete:'),
          const SizedBox(height: AppUIConstants.spacingSm),
          const Text('• All memberships, payments and invoices'),
          const Text(
            '• Student accounts (only if they have no other library memberships)',
          ),
          const SizedBox(height: AppUIConstants.spacingMd),
          Text(
            'Students with memberships in other libraries are preserved.',
            style: AppUIConstants.bodySm.copyWith(color: AppUIConstants.info),
          ),
          const SizedBox(height: AppUIConstants.spacingMd),
          Container(
            padding: const EdgeInsets.all(AppUIConstants.spacingSm),
            decoration: BoxDecoration(
              color: AppUIConstants.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppUIConstants.radiusSm),
            ),
            child: Row(
              children: [
                Icon(Icons.error_rounded, color: AppUIConstants.error),
                const SizedBox(width: AppUIConstants.spacingSm),
                const Expanded(
                  child: Text(
                    'This action CANNOT be undone!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            _deleteLibraryData(context, library);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppUIConstants.error,
            foregroundColor: Colors.white,
          ),
          child: const Text('Delete All Data'),
        ),
      ],
    ),
  );
}

Future<void> _deleteLibraryData(
  BuildContext context,
  LibrarySummary library,
) async {
  final cubit = sl<AdminLibraryManagementCubit>();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AlertDialog(
      content: Row(
        children: [
          CircularProgressIndicator(),
          SizedBox(width: AppUIConstants.spacingLg),
          Text('Deleting library data...'),
        ],
      ),
    ),
  );

  await cubit.deleteLibraryData(library.libraryId);
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pop();

  final state = cubit.state;
  if (state.isSuccess) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(state.successMessage ?? 'Library data deleted'),
        backgroundColor: AppUIConstants.success,
      ),
    );
    context.read<AdminAnalyticsCubit>().loadAnalytics();
  } else if (state.isError) {
    _showError(context, state.errorMessage ?? 'Failed to delete data');
  }
}
