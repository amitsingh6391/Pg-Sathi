import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/room_setup/room_group.dart';
import '../../../domain/room_setup/room_number_parser.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';
import '../../../domain/usecases/create_room_inventory.dart';
import '../../../domain/repositories/membership_repository.dart';
import '../../../domain/core/failure.dart';
import '../../../domain/usecases/delete_bed.dart';
import '../../../domain/usecases/delete_room.dart';
import '../../../domain/usecases/get_beds_by_library.dart';
import '../../../domain/usecases/room_edit_support.dart';
import '../../../domain/usecases/update_bed_rent.dart';
import '../../../domain/usecases/update_room.dart';
import '../../../domain/usecases/get_rooms_by_library.dart';
import 'room_setup_state.dart';

/// Holds the room groups of a room setup and saves them in one go.
class RoomSetupCubit extends Cubit<RoomSetupState> {
  RoomSetupCubit({
    required this.getRoomsByLibrary,
    required this.getBedsByLibrary,
    required this.membershipRepository,
    required this.createRoomInventory,
    required this.updateRoom,
    required this.deleteRoom,
    required this.updateBedRent,
    required this.deleteBed,
  }) : super(const RoomSetupState());

  final GetRoomsByLibrary getRoomsByLibrary;
  final GetBedsByLibrary getBedsByLibrary;
  final MembershipRepository membershipRepository;
  final CreateRoomInventory createRoomInventory;
  final UpdateRoom updateRoom;
  final DeleteRoom deleteRoom;
  final UpdateBedRent updateBedRent;
  final DeleteBed deleteBed;

  String? _libraryId;

  /// Loads the rooms and beds already stored for the PG, so they can be
  /// shown and their room numbers are not reused.
  Future<void> load(String libraryId) async {
    _libraryId = libraryId;
    emit(state.copyWith(status: RoomSetupStatus.loading, clearFailure: true));

    final roomsResult = await getRoomsByLibrary(
      GetRoomsByLibraryParams(libraryId: libraryId),
    );
    final bedsResult = await getBedsByLibrary(
      GetBedsByLibraryParams(libraryId: libraryId),
    );

    final holdersResult = await bedHoldersByBedId(
      membershipRepository,
      libraryId,
    );

    final failure =
        roomsResult.fold<Failure?>((failure) => failure, (_) => null) ??
        bedsResult.fold<Failure?>((failure) => failure, (_) => null) ??
        holdersResult.fold<Failure?>((failure) => failure, (_) => null);
    if (failure != null) {
      emit(state.copyWith(status: RoomSetupStatus.error, failure: failure));
      return;
    }

    final rooms = roomsResult.getOrElse(() => const <PgRoom>[]);
    final beds = bedsResult.getOrElse(() => const <PgBed>[]);
    final holders = holdersResult.getOrElse(() => const {});
    emit(
      state.copyWith(
        status: RoomSetupStatus.ready,
        savedRooms: rooms,
        savedBeds: beds,
        bedHolders: holders,
        existingRoomNumbers: {
          for (final room in rooms) RoomNumberParser.normalize(room.roomNumber),
        },
      ),
    );
  }

  /// Changes a saved room to the number, sharing and rent of [group].
  Future<void> editRoom(String roomId, RoomGroup group) {
    return _runChange(
      () => updateRoom(
        UpdateRoomParams(
          libraryId: _libraryId ?? '',
          roomId: roomId,
          roomNumber: group.roomNumbers.single,
          sharing: group.sharing,
          rentPerBed: group.rentPerBed,
        ),
      ),
      'Room updated',
    );
  }

  Future<void> removeRoom(String roomId) {
    return _runChange(
      () => deleteRoom(
        DeleteRoomParams(libraryId: _libraryId ?? '', roomId: roomId),
      ),
      'Room deleted',
    );
  }

  Future<void> changeBedRent(String bedId, double monthlyRent) {
    return _runChange(
      () => updateBedRent(
        UpdateBedRentParams(
          libraryId: _libraryId ?? '',
          bedId: bedId,
          monthlyRent: monthlyRent,
        ),
      ),
      'Bed rent updated',
    );
  }

  Future<void> removeBed(String bedId) {
    return _runChange(
      () =>
          deleteBed(DeleteBedParams(libraryId: _libraryId ?? '', bedId: bedId)),
      'Bed deleted',
    );
  }

  /// Runs one edit or delete, then reloads so the list shows the new state.
  /// A failure is reported through [RoomSetupState.notice] and nothing changes.
  Future<void> _runChange(
    Future<Either<Failure, void>> Function() action,
    String successMessage,
  ) async {
    final libraryId = _libraryId;
    if (libraryId == null || state.isSaving) return;

    final result = await action();
    final failure = result.fold<Failure?>((failure) => failure, (_) => null);
    if (failure != null) {
      emit(
        state.copyWith(
          notice: RoomSetupNotice(
            failure.message ?? 'Something went wrong. Please try again.',
            isError: true,
          ),
        ),
      );
      return;
    }

    await load(libraryId);
    emit(state.copyWith(notice: RoomSetupNotice(successMessage)));
  }

  void addGroup(RoomGroup group) {
    if (state.isSaving) return;
    emit(
      state.copyWith(
        groups: [...state.groups, group],
        status: _readyStatus,
        clearFailure: true,
      ),
    );
  }

  /// Replaces the group with the same id. Other groups are left untouched.
  void updateGroup(RoomGroup group) {
    if (state.isSaving) return;
    emit(
      state.copyWith(
        groups: [
          for (final existing in state.groups)
            existing.id == group.id ? group : existing,
        ],
        clearEditingGroupId: true,
        status: _readyStatus,
        clearFailure: true,
      ),
    );
  }

  void deleteGroup(String groupId) {
    if (state.isSaving) return;
    final editingThisGroup = state.editingGroupId == groupId;
    emit(
      state.copyWith(
        groups: state.groups.where((g) => g.id != groupId).toList(),
        clearEditingGroupId: editingThisGroup,
        clearFailure: true,
      ),
    );
  }

  void startEditing(String groupId) {
    if (state.isSaving) return;
    emit(state.copyWith(editingGroupId: groupId, clearFailure: true));
  }

  void cancelEditing() {
    emit(state.copyWith(clearEditingGroupId: true));
  }

  /// Saves every group as individual rooms and beds. Calls while a save is
  /// running are ignored, so a double tap cannot create rooms twice.
  Future<void> submit() async {
    final libraryId = _libraryId;
    if (libraryId == null || state.isSaving || !state.hasGroups) return;

    emit(state.copyWith(status: RoomSetupStatus.saving, clearFailure: true));

    final result = await createRoomInventory(
      CreateRoomInventoryParams(libraryId: libraryId, groups: state.groups),
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(status: RoomSetupStatus.error, failure: failure)),
      (created) =>
          emit(state.copyWith(status: RoomSetupStatus.saved, result: created)),
    );
  }

  RoomSetupStatus get _readyStatus =>
      state.status == RoomSetupStatus.error ||
          state.status == RoomSetupStatus.initial
      ? RoomSetupStatus.ready
      : state.status;
}
