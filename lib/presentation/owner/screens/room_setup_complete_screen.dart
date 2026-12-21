import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/router/app_router.dart';
import '../../../domain/entities/library.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/membership_assignment_cubit.dart';
import 'membership_assignment_screen.dart';

/// Shown after rooms and beds are saved. Offers the next steps.
class RoomSetupCompleteScreen extends StatelessWidget {
  const RoomSetupCompleteScreen({
    super.key,
    required this.library,
    required this.roomCount,
    required this.bedCount,
  });

  final Library library;
  final int roomCount;
  final int bedCount;

  /// Routes pushed with Navigator.push sit above go_router's pages, so
  /// `context.go` alone leaves this screen on top. Clear them first.
  void _goToDashboard(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    router.go(AppRoutes.ownerDashboard);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppUIConstants.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppUIConstants.success.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 56,
                    color: AppUIConstants.success,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Rooms Created Successfully!',
                  textAlign: TextAlign.center,
                  style: AppUIConstants.headingMd,
                ),
                const SizedBox(height: 8),
                Text(
                  '${library.name} is ready for residents.',
                  textAlign: TextAlign.center,
                  style: AppUIConstants.bodySm,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    _CountTile(label: 'Rooms created', value: roomCount),
                    const SizedBox(width: 12),
                    _CountTile(label: 'Beds created', value: bedCount),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => _goToDashboard(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppUIConstants.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppUIConstants.radiusMd,
                        ),
                      ),
                    ),
                    child: const Text('Go to Dashboard'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => BlocProvider(
                          create: (_) => sl<MembershipAssignmentCubit>(),
                          child: MembershipAssignmentScreen(library: library),
                        ),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppUIConstants.radiusMd,
                        ),
                      ),
                      side: const BorderSide(color: AppUIConstants.primary),
                    ),
                    child: const Text('Add First Tenant'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppUIConstants.surface,
          borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
          border: Border.all(color: AppUIConstants.border),
        ),
        child: Column(
          children: [
            Text('$value', style: AppUIConstants.statValue),
            const SizedBox(height: 4),
            Text(label, style: AppUIConstants.caption),
          ],
        ),
      ),
    );
  }
}
