/// Builds room numbers for the quick-fill options of room setup.
///
/// Output is plain strings in the form the parser accepts, so generated
/// numbers can be edited like typed ones.
class RoomNumberGenerator {
  const RoomNumberGenerator._();

  static const int maxRooms = 100;

  /// Consecutive numbers, e.g. start 101 and count 5 -> 101, 102, 103, 104, 105.
  /// Returns an empty list when the inputs are out of range.
  static List<String> sequence({required int start, required int count}) {
    if (start < 1 || count < 1 || count > maxRooms) return const [];
    return [for (var i = 0; i < count; i++) '${start + i}'];
  }

  /// Floor-wise numbering: floor 1 gets 101, 102, ...; floor 2 gets 201, 202, ...
  /// Returns an empty list when the inputs are out of range.
  static List<String> floors({
    required int floorCount,
    required int roomsPerFloor,
  }) {
    if (floorCount < 1 || roomsPerFloor < 1) return const [];
    if (floorCount * roomsPerFloor > maxRooms) return const [];
    return [
      for (var floor = 1; floor <= floorCount; floor++)
        for (var room = 1; room <= roomsPerFloor; room++)
          '${floor * 100 + room}',
    ];
  }
}
