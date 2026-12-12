import 'package:flutter/services.dart' show Rect;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/file_download_helper.dart';
import '../../../data/services/member_export_service.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';
import '../../../domain/repositories/room_repository.dart';
import '../../../domain/usecases/cancel_membership.dart';
import '../../../domain/usecases/deactivate_membership.dart';
import '../../../domain/usecases/get_expired_beds.dart';
import '../../../domain/usecases/get_cancelled_beds.dart';
import '../../../domain/usecases/get_occupied_beds.dart';
import '../../../domain/usecases/get_rooms_by_library.dart';
import '../../../domain/usecases/reassign_bed.dart';
import '../../../domain/usecases/update_membership.dart';
import 'occupied_seats_state.dart';

/// Cubit for the occupied beds screen: residents, expired stays and actions.
///
/// Using Cubit (not Bloc) because:
/// - Simple linear state flow: load → display → action → refresh
/// - Actions are straightforward CRUD-like operations
class OccupiedSeatsCubit extends Cubit<OccupiedSeatsState> {
  OccupiedSeatsCubit({
    required this.getOccupiedBeds,
    required this.getExpiredBeds,
    required this.getCancelledBeds,
    required this.getRoomsByLibrary,
    required this.roomRepository,
    required this.reassignBed,
    required this.deactivateMembership,
    required this.cancelMembership,
    required this.updateMembership,
    required this.memberExportService,
  }) : super(const OccupiedSeatsState());

  final GetOccupiedBeds getOccupiedBeds;
  final GetExpiredBeds getExpiredBeds;
  final GetCancelledBeds getCancelledBeds;
  final GetRoomsByLibrary getRoomsByLibrary;
  final RoomRepository roomRepository;
  final ReassignBed reassignBed;
  final DeactivateMembership deactivateMembership;
  final CancelMembership cancelMembership;
  final UpdateMembership updateMembership;
  final MemberExportService memberExportService;

  String? _libraryId;

  /// Loads residents, expired stays, rooms and beds for a PG.
  Future<void> load({required String libraryId}) async {
    _libraryId = libraryId;

    if (isClosed) return;
    emit(
      state.copyWith(status: OccupiedSeatsStatus.loading, clearFailure: true),
    );

    final occupiedResult = await getOccupiedBeds(
      GetOccupiedBedsParams(libraryId: libraryId),
    );
    if (isClosed) return;

    final occupied = occupiedResult.fold<List<OccupiedBedInfo>?>((failure) {
      emit(state.copyWith(status: OccupiedSeatsStatus.error, failure: failure));
      return null;
    }, (beds) => beds);
    if (occupied == null) return;

    final expiredResult = await getExpiredBeds(
      GetExpiredBedsParams(libraryId: libraryId, currentDate: DateTime.now()),
    );
    if (isClosed) return;
    final expired = expiredResult.getOrElse(() => const []);

    final cancelledResult = await getCancelledBeds(
      GetCancelledBedsParams(libraryId: libraryId),
    );
    if (isClosed) return;
    final cancelled = cancelledResult.getOrElse(() => const []);

    final roomsResult = await getRoomsByLibrary(
      GetRoomsByLibraryParams(libraryId: libraryId),
    );
    if (isClosed) return;
    final rooms = roomsResult.getOrElse(() => const <PgRoom>[]);

    final bedsResult = await roomRepository.getBedsByLibrary(libraryId);
    if (isClosed) return;
    final beds = bedsResult.getOrElse(() => const <PgBed>[]);

    emit(
      state.copyWith(
        status: OccupiedSeatsStatus.loaded,
        occupiedBeds: occupied,
        expiredBeds: expired,
        cancelledBeds: cancelled,
        rooms: rooms,
        beds: beds,
      ),
    );
  }

  /// Moves a stay to another bed.
  Future<void> reassign({
    required String membershipId,
    required String newBedId,
  }) async {
    if (isClosed) return;
    emit(
      state.copyWith(
        actionStatus: ActionStatus.inProgress,
        clearActionMessage: true,
      ),
    );

    final result = await reassignBed(
      ReassignBedParams(membershipId: membershipId, newBedId: newBedId),
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          actionStatus: ActionStatus.failure,
          actionMessage: failure.message,
        ),
      ),
      (membership) {
        emit(
          state.copyWith(
            actionStatus: ActionStatus.success,
            actionMessage: 'Stay updated successfully',
          ),
        );
        _refreshList();
      },
    );
  }

  /// Cancels a stay (early exit, frees the bed immediately).
  Future<void> cancel({required String membershipId}) async {
    if (isClosed) return;
    emit(
      state.copyWith(
        actionStatus: ActionStatus.inProgress,
        clearActionMessage: true,
      ),
    );

    final result = await cancelMembership(
      CancelMembershipParams(membershipId: membershipId),
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          actionStatus: ActionStatus.failure,
          actionMessage: failure.message,
        ),
      ),
      (membership) {
        emit(
          state.copyWith(
            actionStatus: ActionStatus.success,
            actionMessage: 'Stay cancelled successfully',
          ),
        );
        _refreshList();
      },
    );
  }

  /// Deactivates a stay (legacy, use cancel for early exit).
  Future<void> deactivate({required String membershipId}) async {
    if (isClosed) return;
    emit(
      state.copyWith(
        actionStatus: ActionStatus.inProgress,
        clearActionMessage: true,
      ),
    );

    final result = await deactivateMembership(
      DeactivateMembershipParams(membershipId: membershipId),
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          actionStatus: ActionStatus.failure,
          actionMessage: failure.message,
        ),
      ),
      (membership) {
        emit(
          state.copyWith(
            actionStatus: ActionStatus.success,
            actionMessage: 'Stay deactivated successfully',
          ),
        );
        _refreshList();
      },
    );
  }

  /// Updates stay details (bed, start date, end date, student name).
  Future<void> updateMembershipDetails({
    required String membershipId,
    String? newBedId,
    DateTime? newStartDate,
    DateTime? newEndDate,
    String? newStudentName,
  }) async {
    if (isClosed) return;
    emit(
      state.copyWith(
        actionStatus: ActionStatus.inProgress,
        clearActionMessage: true,
      ),
    );

    final result = await updateMembership(
      UpdateMembershipParams(
        membershipId: membershipId,
        newBedId: newBedId,
        newStartDate: newStartDate,
        newExpiryDate: newEndDate,
        newStudentName: newStudentName,
      ),
    );

    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          actionStatus: ActionStatus.failure,
          actionMessage: failure.message,
        ),
      ),
      (membership) {
        emit(
          state.copyWith(
            actionStatus: ActionStatus.success,
            actionMessage: 'Stay updated successfully',
          ),
        );
        _refreshList();
      },
    );
  }

  /// Refreshes the residents list.
  Future<void> refresh() async {
    final libraryId = _libraryId;
    if (libraryId != null) {
      await load(libraryId: libraryId);
    }
  }

  /// Resets action status (after showing snackbar).
  void resetActionStatus() {
    if (isClosed) return;
    emit(
      state.copyWith(actionStatus: ActionStatus.idle, clearActionMessage: true),
    );
  }

  /// Changes the sort order for residents.
  void setSortBy(SortBy sortBy) {
    if (isClosed) return;
    emit(state.copyWith(sortBy: sortBy));
  }

  /// Shows only the residents of one room. Null shows all rooms.
  void filterByRoom(String? roomId) {
    if (isClosed) return;
    emit(
      state.copyWith(selectedRoomId: roomId, clearRoomFilter: roomId == null),
    );
  }

  /// Updates search query for filtering students.
  /// Search is performed across name, phone, and bed label.
  void updateSearchQuery(String query) {
    if (isClosed) return;
    emit(state.copyWith(searchQuery: query));
  }

  /// Clears the current search query.
  void clearSearch() {
    if (isClosed) return;
    emit(state.copyWith(clearSearch: true));
  }

  /// Generates and shares an Excel file with all member data for audit purposes.
  /// Includes both active and expired stays.
  Future<void> exportMemberData({
    required String libraryName,
    Rect? sharePositionOrigin,
  }) async {
    if (isClosed) return;
    emit(state.copyWith(isExporting: true));

    try {
      final allStays = [...state.occupiedBeds, ...state.expiredBeds];
      final bytes = memberExportService.generateMemberExcel(
        residents: allStays,
        libraryName: libraryName,
      );

      final sanitized = libraryName.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
      final fileName = '${sanitized}_members.xlsx';

      await FileDownloadHelper.downloadFile(
        bytes: bytes,
        fileName: fileName,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        sharePositionOrigin: sharePositionOrigin,
      );

      if (isClosed) return;
      emit(
        state.copyWith(
          isExporting: false,
          actionStatus: ActionStatus.success,
          actionMessage: 'Tenant data exported successfully',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isExporting: false,
          actionStatus: ActionStatus.failure,
          actionMessage: 'Export failed: ${e.toString()}',
        ),
      );
    }
  }

  void _refreshList() {
    final libraryId = _libraryId;
    if (libraryId != null) {
      load(libraryId: libraryId);
    }
  }
}
