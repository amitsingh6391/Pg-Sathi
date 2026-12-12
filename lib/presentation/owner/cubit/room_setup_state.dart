import 'package:equatable/equatable.dart';

import '../../../domain/core/failure.dart';
import '../../../domain/entities/membership.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';
import '../../../domain/room_setup/room_group.dart';
import '../../../domain/usecases/create_room_inventory.dart';

enum RoomSetupStatus { initial, loading, ready, saving, saved, error }

/// A one-off message for the owner after an edit or delete. Compared by
/// identity, so two identical messages in a row still show twice.
class RoomSetupNotice {
  const RoomSetupNotice(this.message, {this.isError = false});

  final String message;
  final bool isError;
}

class RoomSetupState extends Equatable {
  const RoomSetupState({
    this.status = RoomSetupStatus.initial,
    this.groups = const [],
    this.existingRoomNumbers = const {},
    this.savedRooms = const [],
    this.savedBeds = const [],
    this.bedHolders = const {},
    this.notice,
    this.editingGroupId,
    this.failure,
    this.result,
  });

  final RoomSetupStatus status;

  /// Room groups added in this setup, in the order they were added.
  final List<RoomGroup> groups;

  /// Normalised room numbers already stored for the PG.
  final Set<String> existingRoomNumbers;

  /// Rooms and beds already saved for the PG, shown above the add form.
  final List<PgRoom> savedRooms;
  final List<PgBed> savedBeds;

  /// Stays holding each bed, keyed by bed id. Active wins over reserved.
  final Map<String, MembershipStatus> bedHolders;

  /// Latest result of an edit or delete, for a snackbar.
  final RoomSetupNotice? notice;

  /// Whether a tenant or reserved stay holds [bedId].
  bool isBedHeld(String bedId) => bedHolders.containsKey(bedId);

  /// Status text for a bed: Vacant, Occupied or Reserved.
  String bedStatusText(String bedId) => switch (bedHolders[bedId]) {
    MembershipStatus.active => 'Occupied',
    MembershipStatus.pendingPayment => 'Reserved',
    _ => 'Vacant',
  };

  bool get hasSavedRooms => savedRooms.isNotEmpty;

  /// Saved beds of one room, ordered by bed number.
  List<PgBed> savedBedsOf(String roomId) {
    final beds = savedBeds.where((b) => b.roomId == roomId).toList()
      ..sort((a, b) => a.bedNumber.compareTo(b.bedNumber));
    return beds;
  }

  /// Id of the group being edited in the form, if any.
  final String? editingGroupId;
  final Failure? failure;
  final RoomSetupResult? result;

  bool get isLoading => status == RoomSetupStatus.loading;
  bool get isSaving => status == RoomSetupStatus.saving;
  bool get hasGroups => groups.isNotEmpty;
  RoomSetupSummary get summary => RoomSetupSummary.fromGroups(groups);

  RoomGroup? get editingGroup {
    final id = editingGroupId;
    if (id == null) return null;
    for (final group in groups) {
      if (group.id == id) return group;
    }
    return null;
  }

  /// Room numbers that a group may not use: those already stored for the PG
  /// plus those in other groups of this setup. [exceptGroupId] is the group
  /// being edited, so its own numbers are not counted as taken.
  Set<String> takenRoomNumbersExcept(String? exceptGroupId) {
    return {
      ...existingRoomNumbers,
      for (final group in groups)
        if (group.id != exceptGroupId) ...group.roomNumbers,
    };
  }

  RoomSetupState copyWith({
    RoomSetupStatus? status,
    List<RoomGroup>? groups,
    Set<String>? existingRoomNumbers,
    List<PgRoom>? savedRooms,
    List<PgBed>? savedBeds,
    Map<String, MembershipStatus>? bedHolders,
    RoomSetupNotice? notice,
    String? editingGroupId,
    bool clearEditingGroupId = false,
    Failure? failure,
    bool clearFailure = false,
    RoomSetupResult? result,
  }) {
    return RoomSetupState(
      status: status ?? this.status,
      groups: groups ?? this.groups,
      existingRoomNumbers: existingRoomNumbers ?? this.existingRoomNumbers,
      savedRooms: savedRooms ?? this.savedRooms,
      savedBeds: savedBeds ?? this.savedBeds,
      bedHolders: bedHolders ?? this.bedHolders,
      notice: notice ?? this.notice,
      editingGroupId: clearEditingGroupId
          ? null
          : (editingGroupId ?? this.editingGroupId),
      failure: clearFailure ? null : (failure ?? this.failure),
      result: result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [
    status,
    groups,
    existingRoomNumbers,
    savedRooms,
    savedBeds,
    bedHolders,
    notice,
    editingGroupId,
    failure,
    result,
  ];
}
