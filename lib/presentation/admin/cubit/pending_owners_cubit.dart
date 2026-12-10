import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/owner_interest.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/repositories/user_repository.dart';
import '../../../domain/usecases/set_owner_interest.dart';
import 'admin_analytics_cubit.dart' show OwnerInterestFilter;

/// Loads owners who have registered but not created a library yet.
class PendingOwnersCubit extends Cubit<PendingOwnersState> {
  PendingOwnersCubit({
    required UserRepository userRepository,
    required SetOwnerInterest setOwnerInterest,
  }) : _userRepository = userRepository,
       _setOwnerInterest = setOwnerInterest,
       super(const PendingOwnersState());

  final UserRepository _userRepository;
  final SetOwnerInterest _setOwnerInterest;

  /// [ownerIdsWithLibrary] comes from the already-loaded library list, so no
  /// extra library reads. No-op when already loaded or loading; pass [force]
  /// to reload.
  Future<void> load({
    required Set<String> ownerIdsWithLibrary,
    bool force = false,
  }) async {
    if (state.isLoading || (state.owners != null && !force)) return;
    emit(PendingOwnersState(isLoading: true, filter: state.filter));

    final owners = (await _userRepository.getUsersByRole(
      UserRole.owner,
    )).fold<List<User>?>((_) => null, (d) => d);

    if (owners == null) {
      emit(
        PendingOwnersState(
          error: 'Failed to load owners',
          filter: state.filter,
        ),
      );
      return;
    }

    final pending =
        owners.where((o) => !ownerIdsWithLibrary.contains(o.id)).toList()..sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );
    emit(PendingOwnersState(owners: pending, filter: state.filter));
  }

  void filterByInterest(OwnerInterestFilter filter) {
    emit(state.copyWith(filter: filter));
  }

  /// Updates the list immediately and restores it when the save fails.
  Future<void> updateInterest(String ownerId, OwnerInterest? interest) async {
    final previous = state.owners;
    if (previous == null) return;
    emit(
      state.copyWith(
        owners: [
          for (final owner in previous)
            if (owner.id == ownerId)
              owner.copyWith(
                adminOwnerInterest: interest,
                clearAdminOwnerInterest: interest == null,
              )
            else
              owner,
        ],
      ),
    );

    final result = await _setOwnerInterest(
      SetOwnerInterestParams(ownerId: ownerId, interest: interest),
    );
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(state.copyWith(owners: previous, updateError: failure.message)),
      (_) {},
    );
  }
}

class PendingOwnersState extends Equatable {
  const PendingOwnersState({
    this.owners,
    this.isLoading = false,
    this.error,
    this.filter = OwnerInterestFilter.all,
    this.updateError,
  });

  final List<User>? owners;
  final bool isLoading;
  final String? error;
  final OwnerInterestFilter filter;

  /// Set when saving an interest marker fails.
  final String? updateError;

  int countFor(OwnerInterestFilter filter) => (owners ?? const <User>[])
      .where((o) => filter.matches(o.adminOwnerInterest))
      .length;

  List<User> search(String query) {
    final q = query.trim().toLowerCase();
    return (owners ?? const <User>[])
        .where((o) => filter.matches(o.adminOwnerInterest))
        .where(
          (o) =>
              q.isEmpty ||
              o.displayName.toLowerCase().contains(q) ||
              o.phone.toLowerCase().contains(q) ||
              (o.email?.toLowerCase().contains(q) ?? false),
        )
        .toList();
  }

  PendingOwnersState copyWith({
    List<User>? owners,
    OwnerInterestFilter? filter,
    String? updateError,
  }) {
    return PendingOwnersState(
      owners: owners ?? this.owners,
      isLoading: isLoading,
      error: error,
      filter: filter ?? this.filter,
      updateError: updateError,
    );
  }

  @override
  List<Object?> get props => [owners, isLoading, error, filter, updateError];
}
