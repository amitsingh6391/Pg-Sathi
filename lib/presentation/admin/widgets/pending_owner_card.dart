import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/user.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/pending_owners_cubit.dart';
import '../utils/admin_contact_helper.dart';
import 'library_management/owner_interest_toggle.dart';
import 'owner_notes_section.dart';

/// Card for an owner who has not created a library yet.
class PendingOwnerCard extends StatelessWidget {
  const PendingOwnerCard({super.key, required this.owner});

  final User owner;

  @override
  Widget build(BuildContext context) {
    final createdAt = owner.createdAt;

    return Container(
      margin: const EdgeInsets.only(bottom: AppUIConstants.spacingMd),
      padding: const EdgeInsets.all(AppUIConstants.spacingMd),
      decoration: AppUIConstants.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person_outline_rounded, color: AppUIConstants.warning),
              const SizedBox(width: AppUIConstants.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      owner.displayName,
                      style: AppUIConstants.headingSm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      owner.phone,
                      style: AppUIConstants.bodySm.copyWith(
                        color: AppUIConstants.textSecondary,
                      ),
                    ),
                    if (createdAt != null)
                      Text(
                        'Joined ${DateFormat('MMM d, yyyy').format(createdAt)}',
                        style: AppUIConstants.caption,
                      ),
                  ],
                ),
              ),
              Text(
                'No library',
                style: AppUIConstants.caption.copyWith(
                  color: AppUIConstants.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppUIConstants.spacingMd),
          OwnerInterestToggle(
            interest: owner.adminOwnerInterest,
            onChanged: (interest) => context
                .read<PendingOwnersCubit>()
                .updateInterest(owner.id, interest),
          ),
          const SizedBox(height: AppUIConstants.spacingSm),
          OwnerNotesSection(
            ownerId: owner.id,
            adminId: FirebaseAuth.instance.currentUser?.uid ?? '',
            compact: true,
          ),
          const SizedBox(height: AppUIConstants.spacingMd),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _call(context),
                  icon: const Icon(Icons.phone_rounded, size: 18, color: AppUIConstants.info),
                  label: const Text('Call'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppUIConstants.info,
                    side: const BorderSide(color: AppUIConstants.info),
                  ),
                ),
              ),
              const SizedBox(width: AppUIConstants.spacingMd),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _whatsApp(context),
                  icon: Icon(
                    Icons.message_rounded,
                    size: 18,
                    color: AppUIConstants.success,
                  ),
                  label: const Text('WhatsApp'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppUIConstants.success,
                    side: BorderSide(color: AppUIConstants.success),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _call(BuildContext context) async {
    final success = await AdminContactHelper.callOwner(owner.phone);
    if (!success && context.mounted) {
      _showError(context, 'Could not open phone dialer');
    }
  }

  Future<void> _whatsApp(BuildContext context) async {
    final success = await AdminContactHelper.sendWhatsApp(
      phone: owner.phone,
      message: 'Hello! 👋',
    );
    if (!success && context.mounted) {
      _showError(context, 'Could not open WhatsApp');
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppUIConstants.error),
    );
  }
}
