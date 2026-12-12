import 'package:equatable/equatable.dart';

import '../../../domain/entities/membership.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';

/// A bookable bed together with its room, for resident-facing screens.
class BedOption extends Equatable {
  const BedOption({required this.room, required this.bed});

  final PgRoom room;
  final PgBed bed;

  String get bedId => bed.id;

  /// Same format the owner side stores on a stay, e.g. "101 · Bed 2".
  String get label => bedLabelFor(room.roomNumber, bed.bedNumber);

  /// Monthly rent of this bed (rent is per bed, not per room).
  double get monthlyRent => bed.monthlyRent;

  @override
  List<Object?> get props => [room, bed];
}

/// Bed availability helpers for resident-facing screens.
abstract class BedAvailability {
  /// Active and reserved beds, sorted by room number then bed number.
  static List<BedOption> bookableBeds(List<PgRoom> rooms, List<PgBed> beds) {
    final roomsById = {
      for (final room in rooms)
        if (room.isActive) room.id: room,
    };
    final options = [
      for (final bed in beds)
        if (bed.isActive && roomsById.containsKey(bed.roomId))
          BedOption(room: roomsById[bed.roomId]!, bed: bed),
    ];
    options.sort((a, b) {
      final byRoom = a.room.roomNumber.compareTo(b.room.roomNumber);
      if (byRoom != 0) return byRoom;
      return a.bed.bedNumber.compareTo(b.bed.bedNumber);
    });
    return options;
  }

  /// Ids of beds that an active, reserved or pending stay holds right now.
  static Set<String> takenBedIds(List<Membership> stays) {
    final now = DateTime.now();
    return {
      for (final m in stays)
        if ((m.status == MembershipStatus.active ||
                m.status == MembershipStatus.pendingPayment) &&
            !m.isExpired(now) &&
            m.bedId != null)
          m.bedId!,
    };
  }

  /// Whether [bed] is free to book given the current [stays].
  static bool isFree(BedOption bed, Set<String> takenBedIds) =>
      !takenBedIds.contains(bed.bedId);
}
