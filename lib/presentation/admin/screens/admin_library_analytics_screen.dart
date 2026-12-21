import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection_container.dart';
import '../../../domain/entities/library_summary.dart';
import '../../../domain/repositories/user_repository.dart';
import '../../../domain/usecases/set_owner_interest.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/admin_analytics_cubit.dart';
import '../cubit/follow_up_calls_cubit.dart';
import '../cubit/pending_owners_cubit.dart';
import '../widgets/library_management/library_card.dart';
import '../widgets/library_management/owner_interest_filter_row.dart';
import '../widgets/library_management/library_filter_header.dart';
import '../widgets/pending_owner_card.dart';
import 'admin_follow_up_calls_screen.dart';

/// Admin screen for browsing libraries and owners who have not created one yet.
class AdminLibraryAnalyticsScreen extends StatelessWidget {
  const AdminLibraryAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PendingOwnersCubit(
        userRepository: sl<UserRepository>(),
        setOwnerInterest: sl<SetOwnerInterest>(),
      ),
      child: const _LibrariesView(),
    );
  }
}

enum _LibrarySort {
  newest('Newest First'),
  oldest('Oldest First'),
  occupancyHigh('Highest Occupancy'),
  occupancyLow('Lowest Occupancy'),
  seatsHigh('Most Seats'),
  name('Name (A-Z)'),
  owner('Group by Owner');

  const _LibrarySort(this.label);
  final String label;
}

class _LibrariesView extends StatefulWidget {
  const _LibrariesView();

  @override
  State<_LibrariesView> createState() => _LibrariesViewState();
}

class _LibrariesViewState extends State<_LibrariesView> {
  final _searchController = TextEditingController();
  _LibrarySort _sort = _LibrarySort.newest;
  bool _showPending = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    context.read<AdminAnalyticsCubit>().loadLibrarySummaries();
  }

  void _loadPending({bool force = false}) {
    final ownerIds = context
        .read<AdminAnalyticsCubit>()
        .state
        .librarySummaries
        .map((l) => l.ownerId)
        .toSet();
    context.read<PendingOwnersCubit>().load(
      ownerIdsWithLibrary: ownerIds,
      force: force,
    );
  }

  void _openFollowUpCalls(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<AdminAnalyticsCubit>(),
          child: BlocProvider(
            create: (_) => sl<FollowUpCallsCubit>()..loadMonth(DateTime.now()),
            child: const AdminFollowUpCallsScreen(),
          ),
        ),
      ),
    );
  }

  void _setShowPending(bool value) {
    setState(() => _showPending = value);
    if (value) _loadPending();
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<AdminAnalyticsCubit>().clearLibraryFilter();
    setState(() {});
  }

  void _onSearchChanged(String value) {
    context.read<AdminAnalyticsCubit>().filterLibraries(value);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppUIConstants.background,
      appBar: AppBar(
        title: Text(_showPending ? 'Pending Owners' : 'Libraries'),
        backgroundColor: AppUIConstants.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_showPending) ...[
            IconButton(
              icon: const Icon(Icons.event_note_rounded),
              tooltip: 'Follow-up calls',
              onPressed: () => _openFollowUpCalls(context),
            ),
            PopupMenuButton<_LibrarySort>(
              icon: const Icon(Icons.sort_rounded),
              tooltip: 'Sort',
              onSelected: (value) => setState(() => _sort = value),
              itemBuilder: (_) => [
                for (final sort in _LibrarySort.values)
                  PopupMenuItem(value: sort, child: Text(sort.label)),
              ],
            ),
          ],
        ],
      ),
      body: BlocConsumer<AdminAnalyticsCubit, AdminAnalyticsState>(
        listenWhen: (previous, current) =>
            current.errorMessage != null &&
            current.errorMessage != previous.errorMessage,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppUIConstants.error,
              behavior: SnackBarBehavior.floating,
            ),
          ),
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              _buildHeader(state),
              Expanded(
                child: _showPending
                    ? _buildPendingList()
                    : _buildLibraryList(state),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(AdminAnalyticsState state) {
    return Container(
      padding: const EdgeInsets.all(AppUIConstants.spacingMd),
      color: AppUIConstants.surface,
      child: Column(
        children: [
          LibrarySearchField(
            controller: _searchController,
            hint: _showPending
                ? 'Search by name, phone, or email...'
                : 'Search by name, owner, or area...',
            onChanged: _onSearchChanged,
            onClear: _clearSearch,
          ),
          const SizedBox(height: AppUIConstants.spacingMd),
          Row(
            children: [
              AdminFilterChip(
                label: 'Libraries',
                isSelected: !_showPending,
                onTap: () => _setShowPending(false),
              ),
              const SizedBox(width: AppUIConstants.spacingXs),
              BlocBuilder<PendingOwnersCubit, PendingOwnersState>(
                builder: (context, pending) => AdminFilterChip(
                  label: pending.owners == null
                      ? 'Pending Owners'
                      : 'Pending Owners (${pending.owners!.length})',
                  isSelected: _showPending,
                  onTap: () => _setShowPending(true),
                ),
              ),
            ],
          ),
          if (_showPending) ...[
            const SizedBox(height: AppUIConstants.spacingMd),
            BlocBuilder<PendingOwnersCubit, PendingOwnersState>(
              builder: (context, pending) => OwnerInterestFilterRow(
                selected: pending.filter,
                countFor: pending.countFor,
                onSelected: context.read<PendingOwnersCubit>().filterByInterest,
              ),
            ),
          ],
          if (!_showPending) ...[
            const SizedBox(height: AppUIConstants.spacingMd),
            OwnerInterestFilterRow(
              selected: state.ownerInterestFilter,
              countFor: state.ownerCountFor,
              onSelected: context
                  .read<AdminAnalyticsCubit>()
                  .filterByOwnerInterest,
            ),
            const SizedBox(height: AppUIConstants.spacingMd),
            LibraryStatsRow(libraries: state.librarySummaries),
            const SizedBox(height: AppUIConstants.spacingMd),
            ExpiryFilterRow(
              selected: state.expirationDaysFilter,
              onSelected: context
                  .read<AdminAnalyticsCubit>()
                  .filterByExpirationDays,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLibraryList(AdminAnalyticsState state) {
    final libraries = state.expirationDaysFilter == -1
        ? _sortByRecentlyExpired(state.filteredLibraries)
        : _sortLibraries(state.filteredLibraries);

    final branchCounts = <String, int>{};
    for (final l in state.librarySummaries) {
      branchCounts[l.ownerId] = (branchCounts[l.ownerId] ?? 0) + 1;
    }

    if (libraries.isEmpty) {
      return _EmptyState(
        icon: Icons.business_rounded,
        text: state.ownerInterestFilter == OwnerInterestFilter.all
            ? 'No libraries found'
            : 'No libraries for this filter',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppUIConstants.spacingMd),
      itemCount: libraries.length,
      itemBuilder: (_, i) => LibraryCard(
        library: libraries[i],
        branchCount: branchCounts[libraries[i].ownerId] ?? 1,
      ),
    );
  }

  Widget _buildPendingList() {
    return BlocConsumer<PendingOwnersCubit, PendingOwnersState>(
      listenWhen: (previous, current) =>
          current.updateError != null &&
          current.updateError != previous.updateError,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(state.updateError!),
            backgroundColor: AppUIConstants.error,
            behavior: SnackBarBehavior.floating,
          ),
        ),
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(state.error!, style: AppUIConstants.bodyMd),
                const SizedBox(height: AppUIConstants.spacingMd),
                ElevatedButton(
                  onPressed: () => _loadPending(force: true),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final owners = state.search(_searchController.text);
        if (owners.isEmpty) {
          return _EmptyState(
            icon: Icons.person_outline_rounded,
            text: state.filter == OwnerInterestFilter.all
                ? 'No pending owners'
                : 'No pending owners for this filter',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppUIConstants.spacingMd),
          itemCount: owners.length,
          itemBuilder: (_, i) => PendingOwnerCard(owner: owners[i]),
        );
      },
    );
  }

  List<LibrarySummary> _sortByRecentlyExpired(List<LibrarySummary> libraries) {
    return List.of(
      libraries,
    )..sort((a, b) => b.subscriptionEndDate!.compareTo(a.subscriptionEndDate!));
  }

  List<LibrarySummary> _sortLibraries(List<LibrarySummary> libraries) {
    final sorted = List.of(libraries);
    switch (_sort) {
      case _LibrarySort.newest:
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case _LibrarySort.oldest:
        sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case _LibrarySort.occupancyHigh:
        sorted.sort((a, b) => b.occupancyPercent.compareTo(a.occupancyPercent));
      case _LibrarySort.occupancyLow:
        sorted.sort((a, b) => a.occupancyPercent.compareTo(b.occupancyPercent));
      case _LibrarySort.seatsHigh:
        sorted.sort((a, b) => b.totalSeats.compareTo(a.totalSeats));
      case _LibrarySort.owner:
        sorted.sort((a, b) {
          final byOwner = a.ownerName.toLowerCase().compareTo(
            b.ownerName.toLowerCase(),
          );
          if (byOwner != 0) return byOwner;
          final byId = a.ownerId.compareTo(b.ownerId);
          return byId != 0 ? byId : a.createdAt.compareTo(b.createdAt);
        });
      case _LibrarySort.name:
        sorted.sort(
          (a, b) => a.libraryName.toLowerCase().compareTo(
            b.libraryName.toLowerCase(),
          ),
        );
    }
    return sorted;
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: AppUIConstants.textTertiary),
          const SizedBox(height: AppUIConstants.spacingMd),
          Text(text, style: AppUIConstants.bodyMd),
        ],
      ),
    );
  }
}
