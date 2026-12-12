import 'package:equatable/equatable.dart';

import 'pg_bed.dart';
import 'pg_room.dart';

/// A room together with the beds generated for it. Written as one unit so a
/// room is never saved without its beds.
class PgRoomInventory extends Equatable {
  const PgRoomInventory({required this.room, required this.beds});

  final PgRoom room;
  final List<PgBed> beds;

  /// Number of Firestore writes needed to store this room and its beds.
  int get writeCount => 1 + beds.length;

  @override
  List<Object?> get props => [room, beds];
}
