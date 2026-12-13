import 'package:material_ui/material_ui.dart';

import '../../../../domain/usecases/get_student_memberships.dart';
import '../../../core/app_ui_constants.dart';
import '../../cubit/student_home_state.dart';
import '../../home/home_navigator.dart';
import 'quick_actions.dart';

/// "Your stay" actions under the featured membership. Each row says what it
/// opens and, for documents, the current state in words.
class HomeQuickActionsSection extends StatelessWidget {
  const HomeQuickActionsSection({
    super.key,
    required this.memberships,
    required this.documentStatus,
    required this.navigator,
  });

  final List<StudentMembershipInfo> memberships;
  final DocumentVerificationStatus documentStatus;
  final StudentHomeNavigator navigator;

  @override
  Widget build(BuildContext context) {
    final (docStatus, docColor) = switch (documentStatus) {
      DocumentVerificationStatus.verified => (
        'Verified',
        AppUIConstants.success,
      ),
      DocumentVerificationStatus.pending => (
        'Under review',
        AppUIConstants.warning,
      ),
      DocumentVerificationStatus.none => (
        'Upload needed',
        AppUIConstants.error,
      ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: HomeQuickActions(
        actions: [
          HomeQuickAction(
            icon: Icons.receipt_long_rounded,
            label: 'Invoices',
            subtitle: 'Payment history and receipts',
            onTap: () => navigator.invoices(context),
          ),
          HomeQuickAction(
            icon: Icons.folder_open_rounded,
            label: 'Documents',
            subtitle: 'ID and onboarding papers',
            status: docStatus,
            statusColor: docColor,
            onTap: () => navigator.documents(context),
          ),
        ],
      ),
    );
  }
}
