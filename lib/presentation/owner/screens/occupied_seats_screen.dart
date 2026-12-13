import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/library.dart';
import '../../../domain/entities/payment.dart';
import '../../../domain/usecases/get_occupied_beds.dart';
import '../../core/app_ui_constants.dart';
import '../../core/widgets/premium_kit.dart';
import '../cubit/occupied_seats_cubit.dart';
import '../cubit/occupied_seats_state.dart';
import '../widgets/occupied_seats/occupied_seats_actions.dart';
import '../widgets/occupied_seats/occupied_seats_empty_views.dart';
import '../widgets/occupied_seats/occupied_seats_list.dart';

/// Residents screen: search, filter tabs and resident cards.
/// Filters: All | New joined | Pending | Partial | Expired | Due Today | Cancelled.
class OccupiedSeatsScreen extends StatefulWidget {
  const OccupiedSeatsScreen({super.key, required this.library});

  final Library library;

  @override
  State<OccupiedSeatsScreen> createState() => _OccupiedSeatsScreenState();
}

class _Filter {
  const _Filter({
    required this.label,
    required this.pick,
    this.emptyMessage,
    this.emptyIcon,
    this.showExpired = false,
    this.showCancelled = false,
  });

  final String label;
  final List<OccupiedBedInfo> Function(OccupiedSeatsState state) pick;
  final String? emptyMessage;
  final IconData? emptyIcon;
  final bool showExpired;
  final bool showCancelled;
}

class _OccupiedSeatsScreenState extends State<OccupiedSeatsScreen> {
  // Search functionality
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  Timer? _debounceTimer;
  static const _debounceDuration = Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    _loadResidents();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      if (mounted) {
        context.read<OccupiedSeatsCubit>().updateSearchQuery(
          _searchController.text,
        );
      }
    });
  }

  void _loadResidents() {
    context.read<OccupiedSeatsCubit>().load(libraryId: widget.library.id);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<OccupiedSeatsCubit>().clearSearch();
    _searchFocusNode.unfocus();
  }

  static final List<_Filter> _filters = [
    _Filter(label: 'All', pick: (s) => s.occupiedBeds),
    _Filter(
      label: 'New joined',
      pick: (s) => s.occupiedBeds.where((e) => e.isJoinedThisMonth).toList(),
      emptyMessage: 'No residents joined this month',
      emptyIcon: Icons.person_add_alt_1_rounded,
    ),
    _Filter(
      label: 'Pending',
      pick: (s) => s.occupiedBeds.where((e) => e.isReserved).toList(),
      emptyMessage: 'No pending residents',
      emptyIcon: Icons.hourglass_empty_rounded,
    ),
    _Filter(
      label: 'Partial',
      pick: (s) =>
          s.occupiedBeds.where((e) => e.membership.hasPartialPayment).toList(),
      emptyMessage: 'No partial payments',
      emptyIcon: Icons.payment_rounded,
    ),
    _Filter(
      label: 'Expired',
      pick: (s) => s.expiredBeds,
      emptyMessage: 'No expired stays',
      emptyIcon: Icons.event_busy_rounded,
      showExpired: true,
    ),
    _Filter(
      label: 'Due Today',
      pick: (s) => s.occupiedBeds.where((e) => e.isExpiringToday).toList(),
      emptyMessage: 'No rent due today',
      emptyIcon: Icons.event_repeat_rounded,
    ),
    _Filter(
      label: 'Cancelled',
      pick: (s) => s.cancelledBeds,
      emptyMessage: 'No cancelled stays',
      emptyIcon: Icons.cancel_outlined,
      showCancelled: true,
    ),
  ];

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _filters.length,
      child: Scaffold(
        backgroundColor: AppUIConstants.background,
        body: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: BlocBuilder<OccupiedSeatsCubit, OccupiedSeatsState>(
                buildWhen: (prev, curr) =>
                    prev.status != curr.status ||
                    prev.occupiedBeds != curr.occupiedBeds ||
                    prev.expiredBeds != curr.expiredBeds ||
                    prev.cancelledBeds != curr.cancelledBeds ||
                    prev.beds != curr.beds ||
                    prev.rooms != curr.rooms ||
                    prev.searchQuery != curr.searchQuery ||
                    prev.sortBy != curr.sortBy ||
                    prev.actionStatus != curr.actionStatus,
                builder: (context, state) {
                  if (state.isLoading &&
                      state.occupiedBeds.isEmpty &&
                      state.expiredBeds.isEmpty) {
                    return const _ResidentsSkeleton();
                  }
                  return _buildContent();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Top bar + search (fixed)
  // -------------------------------------------------------------------------

  Widget _buildTopBar() {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: _buildTopBarContent(),
    );
  }

  Widget _buildTopBarContent() {
    return Container(
      decoration: const BoxDecoration(
        color: AppUIConstants.surface,
        border: Border(bottom: BorderSide(color: AppUIConstants.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppUIConstants.textPrimary,
                    tooltip: 'Back',
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Residents', style: AppUIConstants.headingMd),
                        Text(
                          widget.library.name,
                          style: AppUIConstants.bodySm,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  BlocBuilder<OccupiedSeatsCubit, OccupiedSeatsState>(
                    buildWhen: (prev, curr) =>
                        prev.isExporting != curr.isExporting,
                    builder: (context, state) {
                      if (state.isExporting) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppUIConstants.primary,
                            ),
                          ),
                        );
                      }
                      return _TopIconButton(
                        icon: Icons.file_download_outlined,
                        tooltip: 'Export to Excel',
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          context.read<OccupiedSeatsCubit>().exportMemberData(
                            libraryName: widget.library.name,
                          );
                        },
                      );
                    },
                  ),
                  _TopIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.read<OccupiedSeatsCubit>().refresh();
                    },
                  ),
                  _TopIconButton(
                    icon: Icons.tune_rounded,
                    tooltip: 'Sort',
                    onPressed: () => showOccupiedBedsSortDialog(context),
                  ),
                ],
              ),
            ),
            _buildSummaryStrip(),
            _buildSearchBar(),
            _buildTabBar(),
          ],
        ),
      ),
    );
  }

  /// Live counts for the header: active residents, ending soon, expired.
  Widget _buildSummaryStrip() {
    return BlocBuilder<OccupiedSeatsCubit, OccupiedSeatsState>(
      buildWhen: (prev, curr) =>
          prev.occupiedBeds != curr.occupiedBeds ||
          prev.expiredBeds != curr.expiredBeds,
      builder: (context, state) {
        final active = state.occupiedBeds.length;
        final ending = state.occupiedBeds.where((b) => b.isExpiringSoon).length;
        final expired = state.expiredBeds.length;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            children: [
              _SummaryPill(
                value: active,
                label: 'Active',
                color: AppUIConstants.success,
              ),
              const SizedBox(width: 8),
              _SummaryPill(
                value: ending,
                label: 'Ending soon',
                color: AppUIConstants.warning,
              ),
              const SizedBox(width: 8),
              _SummaryPill(
                value: expired,
                label: 'Expired',
                color: AppUIConstants.error,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppUIConstants.divider)),
      ),
      child: TabBar(
        isScrollable: true,
        onTap: (_) => HapticFeedback.selectionClick(),
        indicator: BoxDecoration(
          color: AppUIConstants.primarySoft,
          borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: const EdgeInsets.symmetric(vertical: 8),
        dividerColor: Colors.transparent,
        labelColor: AppUIConstants.primary,
        unselectedLabelColor: AppUIConstants.textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
        tabAlignment: TabAlignment.start,
        labelPadding: const EdgeInsets.symmetric(horizontal: 14),
        tabs: [for (final f in _filters) Tab(height: 40, text: f.label)],
      ),
    );
  }

  Widget _buildSearchBar() {
    return BlocBuilder<OccupiedSeatsCubit, OccupiedSeatsState>(
      buildWhen: (prev, curr) => prev.hasActiveSearch != curr.hasActiveSearch,
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            style: AppUIConstants.bodyLg.copyWith(fontWeight: FontWeight.w500),
            cursorColor: AppUIConstants.primary,
            decoration: InputDecoration(
              hintText: 'Search name, phone, room or bed',
              hintStyle: AppUIConstants.bodyMd.copyWith(
                color: AppUIConstants.textTertiary,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppUIConstants.textTertiary,
                size: 20,
              ),
              suffixIcon: state.hasActiveSearch
                  ? IconButton(
                      onPressed: _clearSearch,
                      icon: const Icon(
                        Icons.cancel_rounded,
                        color: AppUIConstants.textTertiary,
                        size: 18,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: AppUIConstants.surfaceMuted,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
                borderSide: const BorderSide(
                  color: AppUIConstants.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // Scrolling content: filters, residents
  // -------------------------------------------------------------------------

  // -------------------------------------------------------------------------
  // Scrolling content: filters, residents
  // -------------------------------------------------------------------------

  Widget _buildContent() {
    return BlocConsumer<OccupiedSeatsCubit, OccupiedSeatsState>(
      listener: (context, state) {
        if (state.actionStatus == ActionStatus.success) {
          showOccupiedBedsSnackBar(
            context,
            state.actionMessage ?? 'Action completed',
            isError: false,
          );
          context.read<OccupiedSeatsCubit>().resetActionStatus();
        } else if (state.actionStatus == ActionStatus.failure) {
          showOccupiedBedsSnackBar(
            context,
            state.actionMessage ?? 'Action failed',
            isError: true,
          );
          context.read<OccupiedSeatsCubit>().resetActionStatus();
        }
      },
      builder: (context, state) {
        if (state.isLoading) {
          return const _ResidentsSkeleton();
        }

        if (state.status == OccupiedSeatsStatus.error) {
          return OccupiedBedsErrorView(
            message: state.failure?.message ?? 'Failed to load',
            onRetry: () => context.read<OccupiedSeatsCubit>().refresh(),
          );
        }

        final tabs = DefaultTabController.of(context);
        return TabBarView(
          children: [
            for (var i = 0; i < _filters.length; i++)
              _buildResidentList(
                residents: sortOccupiedBeds(
                  state.searchBeds(_filters[i].pick(state)),
                  state.sortBy,
                ),
                state: state,
                emptyMessage: _filters[i].emptyMessage,
                emptyIcon: _filters[i].emptyIcon,
                showExpired: _filters[i].showExpired,
                showCancelled: _filters[i].showCancelled,
                header: const SizedBox(height: 16),
                emptyActionLabel: i != 0 ? 'Show all residents' : 'Refresh',
                onEmptyAction: i != 0
                    ? () => tabs.animateTo(0)
                    : () => context.read<OccupiedSeatsCubit>().refresh(),
              ),
          ],
        );
      },
    );
  }

  /// Builds the resident list, wiring callbacks to action handlers.
  Widget _buildResidentList({
    required List<OccupiedBedInfo> residents,
    required OccupiedSeatsState state,
    String? emptyMessage,
    IconData? emptyIcon,
    bool showExpired = false,
    bool showCancelled = false,
    Widget? header,
    String? emptyActionLabel,
    VoidCallback? onEmptyAction,
  }) {
    return OccupiedBedsList(
      residents: residents,
      isActionInProgress: state.isActionInProgress,
      onCancel: (resident) => _onCancel(context, resident),
      onEdit: (resident) => _onEdit(context, resident),
      onSendReminder: (resident) => _onSendReminder(context, resident),
      onConvertPending: (resident, {bool forUpcomingPlan = false}) =>
          _onConvertPending(
            context,
            resident,
            forUpcomingPlan: forUpcomingPlan,
          ),
      onReassign: (resident) => _onEdit(context, resident),
      onRefund: (resident) => _onRefund(context, resident),
      libraryId: widget.library.id,
      library: widget.library,
      emptyMessage: emptyMessage,
      emptyIcon: emptyIcon,
      hasActiveSearch: state.hasActiveSearch,
      searchQuery: state.searchQuery,
      showExpired: showExpired,
      showCancelled: showCancelled,
      header: header,
      onClearSearch: _clearSearch,
      emptyActionLabel: emptyActionLabel,
      onEmptyAction: onEmptyAction,
    );
  }

  // -------------------------------------------------------------------------
  // Action handler delegates
  // -------------------------------------------------------------------------

  void _onCancel(BuildContext context, OccupiedBedInfo resident) {
    showCancelMembershipDialog(
      context,
      bedInfo: resident,
      cubit: context.read<OccupiedSeatsCubit>(),
    );
  }

  void _onEdit(BuildContext context, OccupiedBedInfo resident) {
    showEditBedDialog(
      context,
      bedInfo: resident,
      library: widget.library,
      cubit: context.read<OccupiedSeatsCubit>(),
    );
  }

  void _onSendReminder(BuildContext context, OccupiedBedInfo resident) {
    sendOccupiedBedsReminder(
      context,
      bedInfo: resident,
      library: widget.library,
    );
  }

  void _onConvertPending(
    BuildContext context,
    OccupiedBedInfo resident, {
    bool forUpcomingPlan = false,
  }) {
    final effectiveResident =
        forUpcomingPlan && resident.upcomingMembership != null
        ? OccupiedBedInfo(
            bedId: resident.bedId,
            membership: resident.upcomingMembership!,
            studentName: resident.studentName,
            studentPhone: resident.studentPhone,
            studentAvatarUrl: resident.studentAvatarUrl,
            upcomingMembership: null,
          )
        : resident;

    showConvertPendingDialog(
      context,
      bedInfo: effectiveResident,
      onSnackBar: (message, {required isError}) =>
          showOccupiedBedsSnackBar(context, message, isError: isError),
      onExecute:
          (
            bedInfo,
            ownerId, {
            amountPaid,
            isPartial = false,
            notes,
            discount = 0.0,
            required PaymentMode paymentMethod,
          }) => executeConvertPending(
            context,
            bedInfo: bedInfo,
            ownerId: ownerId,
            cubit: context.read<OccupiedSeatsCubit>(),
            onSnackBar: (message, {required isError}) =>
                showOccupiedBedsSnackBar(context, message, isError: isError),
            amountPaid: amountPaid,
            isPartial: isPartial,
            notes: notes,
            discount: discount,
            paymentMethod: paymentMethod,
          ),
    );
  }

  Future<void> _onRefund(BuildContext context, OccupiedBedInfo resident) async {
    await handleOccupiedBedsRefund(
      context,
      bedInfo: resident,
      cubit: context.read<OccupiedSeatsCubit>(),
    );
  }
}

/// Section title with horizontal page padding for use inside list headers.
class PremiumSectionHeaderPadded extends StatelessWidget {
  const PremiumSectionHeaderPadded({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: PremiumSectionHeader(title),
  );
}

/// Pulsing skeleton shown while residents load.
class _ResidentsSkeleton extends StatefulWidget {
  const _ResidentsSkeleton();

  @override
  State<_ResidentsSkeleton> createState() => _ResidentsSkeletonState();
}

class _ResidentsSkeletonState extends State<_ResidentsSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _block(double h, {double? w, double r = 8}) => Container(
    height: h,
    width: w,
    decoration: BoxDecoration(
      color: AppUIConstants.surfaceMuted,
      borderRadius: BorderRadius.circular(r),
    ),
  );

  /// Mirrors the resident card: avatar, name and phone, status pill, and the
  /// facts strip, so the loading state matches what replaces it.
  Widget _residentCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusLg),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppUIConstants.surfaceMuted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _block(14, w: 140),
                    const SizedBox(height: 8),
                    _block(10, w: 96),
                  ],
                ),
              ),
              _block(22, w: 64, r: AppUIConstants.radiusFull),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: AppUIConstants.background,
              borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
            ),
            child: Row(
              children: [
                Expanded(child: _block(28)),
                const SizedBox(width: 12),
                Expanded(child: _block(28)),
                const SizedBox(width: 12),
                Expanded(child: _block(28)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_c),
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          for (var i = 0; i < 4; i++) ...[
            _residentCard(),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        foregroundColor: AppUIConstants.textSecondary,
        backgroundColor: AppUIConstants.surfaceMuted,
        fixedSize: const Size(40, 40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
        ),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.value,
    required this.label,
    required this.color,
  });

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
        ),
        child: Row(
          children: [
            Text(
              '$value',
              style: AppUIConstants.headingMd.copyWith(color: color),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppUIConstants.bodySm.copyWith(
                  color: AppUIConstants.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
