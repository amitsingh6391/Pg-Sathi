import 'package:equatable/equatable.dart';

import '../../../domain/core/failure.dart';
import '../../../domain/entities/membership.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';

/// State for the owner's membership assignment flow.
///
/// The owner picks a bed (bed-first). Rooms and beds come from the room setup;
/// memberships tell which beds are taken (active) or reserved (pending payment).
class MembershipAssignmentState extends Equatable {
  const MembershipAssignmentState({
    this.status = MembershipAssignmentStatus.initial,
    this.memberships = const [],
    this.rooms = const [],
    this.beds = const [],
    this.selectedBedId,
    this.selectedRoomId,
    this.failure,
    this.savedMembership,
  });

  final MembershipAssignmentStatus status;
  final List<Membership> memberships;
  final List<PgRoom> rooms;
  final List<PgBed> beds;
  final String? selectedBedId;
  final String? selectedRoomId;
  final Failure? failure;
  final Membership? savedMembership;

  /// Active rooms of the PG.
  List<PgRoom> get activeRooms => rooms.where((r) => r.isActive).toList();

  /// Active beds of the PG.
  List<PgBed> get activeBeds => beds.where((b) => b.isActive).toList();

  PgRoom? roomById(String roomId) {
    for (final room in rooms) {
      if (room.id == roomId) return room;
    }
    return null;
  }

  PgBed? bedById(String bedId) {
    for (final bed in beds) {
      if (bed.id == bedId) return bed;
    }
    return null;
  }

  PgBed? get selectedBed {
    final bedId = selectedBedId;
    if (bedId == null) return null;
    return bedById(bedId);
  }

  PgRoom? get selectedRoom {
    final roomId = selectedBed?.roomId ?? selectedRoomId;
    if (roomId == null) return null;
    return roomById(roomId);
  }

  /// Display label for the selected bed, e.g. "Room 101 · Bed 2".
  String? get selectedBedLabel {
    final room = selectedRoom;
    final bed = selectedBed;
    if (room == null || bed == null) return null;
    return bedLabelFor(room.roomNumber, bed.bedNumber);
  }

  /// Sharing label of the selected bed's room, e.g. "Double Sharing".
  String? get selectedRoomLabel => selectedRoom?.sharingLabel;

  /// Returns the active or reserved stay on a bed, if any.
  Membership? existingMembershipForBed(String bedId) {
    for (final m in memberships) {
      if (m.bedId != bedId) continue;
      if (m.status == MembershipStatus.active ||
          m.status == MembershipStatus.pendingPayment) {
        return m;
      }
    }
    return null;
  }

  /// Whether a bed has an active stay right now.
  bool isBedOccupied(String bedId) => memberships.any(
    (m) => m.bedId == bedId && m.status == MembershipStatus.active,
  );

  /// Whether a bed is held by a pending (reserved) stay.
  bool isBedReserved(String bedId) => memberships.any(
    (m) => m.bedId == bedId && m.status == MembershipStatus.pendingPayment,
  );

  BedLayoutStatus bedLayoutStatus(String bedId) {
    if (isBedOccupied(bedId)) return BedLayoutStatus.occupied;
    if (isBedReserved(bedId)) return BedLayoutStatus.reserved;
    return BedLayoutStatus.available;
  }

  bool get isLoading => status == MembershipAssignmentStatus.loading;
  bool get isSubmitting => status == MembershipAssignmentStatus.submitting;
  bool get isSuccess => status == MembershipAssignmentStatus.success;
  bool get isError => status == MembershipAssignmentStatus.error;

  bool get canSubmit => selectedBedId != null && !isSubmitting;

  MembershipAssignmentState copyWith({
    MembershipAssignmentStatus? status,
    List<Membership>? memberships,
    List<PgRoom>? rooms,
    List<PgBed>? beds,
    String? selectedBedId,
    String? selectedRoomId,
    Failure? failure,
    Membership? savedMembership,
    bool clearSelectedBed = false,
    bool clearFailure = false,
    bool clearSavedMembership = false,
  }) {
    return MembershipAssignmentState(
      status: status ?? this.status,
      memberships: memberships ?? this.memberships,
      rooms: rooms ?? this.rooms,
      beds: beds ?? this.beds,
      selectedBedId: clearSelectedBed
          ? null
          : (selectedBedId ?? this.selectedBedId),
      selectedRoomId: clearSelectedBed
          ? null
          : (selectedRoomId ?? this.selectedRoomId),
      failure: clearFailure ? null : (failure ?? this.failure),
      savedMembership: clearSavedMembership
          ? null
          : (savedMembership ?? this.savedMembership),
    );
  }

  @override
  List<Object?> get props => [
    status,
    memberships,
    rooms,
    beds,
    selectedBedId,
    selectedRoomId,
    failure,
    savedMembership,
  ];
}

enum MembershipAssignmentStatus {
  initial,
  loading,
  loaded,
  submitting,
  success,
  error,
}

enum BedLayoutStatus { available, occupied, reserved }
