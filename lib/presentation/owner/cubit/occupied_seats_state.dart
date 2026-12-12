import 'package:equatable/equatable.dart';

import '../../../domain/core/failure.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';
import '../../../domain/usecases/get_occupied_beds.dart';

/// A bed a stay can be moved to, with a label such as "101 · Bed 2".
class BedChoice extends Equatable {
  const BedChoice({required this.bedId, required this.label, this.monthlyRent});

  final String bedId;
  final String label;
  final double? monthlyRent;

  @override
  List<Object?> get props => [bedId, label, monthlyRent];
}

/// Sorting options for the resident list.
enum SortBy { bedLabel, dateExpiring, status, name, daysRemaining, addedDate }

/// State for the occupied beds screen.
/// Holds the residents (occupied and reserved beds), expired stays, and the
/// full room and bed inventory used by the bed map.
class OccupiedSeatsState extends Equatable {
  const OccupiedSeatsState({
    this.status = OccupiedSeatsStatus.initial,
    this.occupiedBeds = const [],
    this.expiredBeds = const [],
    this.cancelledBeds = const [],
    this.rooms = const [],
    this.beds = const [],
    this.failure,
    this.actionStatus = ActionStatus.idle,
    this.actionMessage,
    this.selectedRoomId,
    this.searchQuery = '',
    this.sortBy = SortBy.bedLabel,
    this.isExporting = false,
  });

  final OccupiedSeatsStatus status;

  /// Active and reserved stays, one per bed.
  final List<OccupiedBedInfo> occupiedBeds;

  /// Expired stays, shown separately for audit.
  final List<OccupiedBedInfo> expiredBeds;

  /// Cancelled stays (newest first), kept on the Cancelled tab instead of
  /// being removed.
  final List<OccupiedBedInfo> cancelledBeds;

  /// Every room of the PG.
  final List<PgRoom> rooms;

  /// Every bed of the PG, including inactive ones.
  final List<PgBed> beds;

  final Failure? failure;
  final ActionStatus actionStatus;
  final String? actionMessage;

  /// Room shown on its own in the list. Null means all rooms.
  final String? selectedRoomId;

  /// Current search query for filtering students.
  final String searchQuery;

  /// Current sort preference.
  final SortBy sortBy;

  /// Whether an Excel export is in progress.
  final bool isExporting;

  bool get isLoading => status == OccupiedSeatsStatus.loading;
  bool get isActionInProgress => actionStatus == ActionStatus.inProgress;

  /// Whether a search is currently active.
  bool get hasActiveSearch => searchQuery.trim().isNotEmpty;

  /// Active beds (not deactivated) that have no resident right now.
  List<PgBed> get vacantBeds {
    final takenIds = occupiedBeds.map((b) => b.bedId).toSet();
    return beds
        .where((bed) => bed.isActive && !takenIds.contains(bed.id))
        .toList();
  }

  /// Beds a stay can be moved to: every active bed with no other resident,
  /// plus [currentBedId] so the current bed stays selectable.
  List<BedChoice> bedChoicesFor(String? currentBedId) {
    final roomsById = {for (final room in rooms) room.id: room};
    final takenIds = occupiedBeds
        .where((b) => b.bedId != currentBedId)
        .map((b) => b.bedId)
        .toSet();

    final choices = <BedChoice>[];
    for (final bed in beds) {
      if (!bed.isActive) continue;
      if (bed.id != currentBedId && takenIds.contains(bed.id)) continue;
      final room = roomsById[bed.roomId];
      if (room == null) continue;
      choices.add(
        BedChoice(
          bedId: bed.id,
          label: bedLabelFor(room.roomNumber, bed.bedNumber),
          monthlyRent: bed.monthlyRent,
        ),
      );
    }
    choices.sort((a, b) => a.label.compareTo(b.label));
    return choices;
  }

  /// Residents filtered by the selected room.
  List<OccupiedBedInfo> get filteredBeds {
    final roomId = selectedRoomId;
    if (roomId == null) return occupiedBeds;
    final bedIdsInRoom = beds
        .where((bed) => bed.roomId == roomId)
        .map((bed) => bed.id)
        .toSet();
    return occupiedBeds
        .where((bed) => bedIdsInRoom.contains(bed.bedId))
        .toList();
  }

  /// Searches residents by student name, phone number, or bed label.
  /// Returns all residents if the query is empty.
  List<OccupiedBedInfo> searchBeds(List<OccupiedBedInfo> residents) {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return residents;

    return residents.where((resident) {
      // Search by student name
      final name = resident.studentName?.toLowerCase() ?? '';
      if (name.contains(query)) return true;

      // Search by phone number (normalized: remove +91, spaces, etc.)
      final phone =
          resident.studentPhone?.replaceAll(RegExp(r'[+\s-]'), '') ?? '';
      final normalizedQuery = query.replaceAll(RegExp(r'[+\s-]'), '');
      if (phone.contains(normalizedQuery)) return true;

      // Search by membership phone (fallback)
      final membershipPhone = resident.membership.phoneNumber.replaceAll(
        RegExp(r'[+\s-]'),
        '',
      );
      if (membershipPhone.contains(normalizedQuery)) return true;

      // Search by bed label (e.g., "Room 101 · Bed 2" or "101")
      final label = resident.bedLabel.toLowerCase();
      if (label.contains(query)) return true;

      return false;
    }).toList();
  }

  OccupiedSeatsState copyWith({
    OccupiedSeatsStatus? status,
    List<OccupiedBedInfo>? occupiedBeds,
    List<OccupiedBedInfo>? expiredBeds,
    List<OccupiedBedInfo>? cancelledBeds,
    List<PgRoom>? rooms,
    List<PgBed>? beds,
    Failure? failure,
    ActionStatus? actionStatus,
    String? actionMessage,
    String? selectedRoomId,
    String? searchQuery,
    SortBy? sortBy,
    bool? isExporting,
    bool clearFailure = false,
    bool clearActionMessage = false,
    bool clearRoomFilter = false,
    bool clearSearch = false,
  }) {
    return OccupiedSeatsState(
      status: status ?? this.status,
      occupiedBeds: occupiedBeds ?? this.occupiedBeds,
      expiredBeds: expiredBeds ?? this.expiredBeds,
      cancelledBeds: cancelledBeds ?? this.cancelledBeds,
      rooms: rooms ?? this.rooms,
      beds: beds ?? this.beds,
      failure: clearFailure ? null : (failure ?? this.failure),
      actionStatus: actionStatus ?? this.actionStatus,
      actionMessage: clearActionMessage
          ? null
          : (actionMessage ?? this.actionMessage),
      selectedRoomId: clearRoomFilter
          ? null
          : (selectedRoomId ?? this.selectedRoomId),
      searchQuery: clearSearch ? '' : (searchQuery ?? this.searchQuery),
      sortBy: sortBy ?? this.sortBy,
      isExporting: isExporting ?? this.isExporting,
    );
  }

  @override
  List<Object?> get props => [
    status,
    occupiedBeds,
    expiredBeds,
    cancelledBeds,
    rooms,
    beds,
    failure,
    actionStatus,
    actionMessage,
    selectedRoomId,
    searchQuery,
    sortBy,
    isExporting,
  ];
}

enum OccupiedSeatsStatus { initial, loading, loaded, error }

enum ActionStatus { idle, inProgress, success, failure }
