import 'package:equatable/equatable.dart';

import '../../../domain/entities/library.dart';
import '../../../domain/entities/membership.dart';
import '../../../domain/entities/user.dart';
import 'bed_availability.dart';

/// Outcome of resolving a PG invite link (QR scan).
enum PgInviteStatus { loading, ready, needsLogin, notFound, error }

class PgInviteState extends Equatable {
  const PgInviteState({
    this.status = PgInviteStatus.loading,
    this.library,
    this.user,
    this.beds = const [],
    this.occupied,
    this.pendingRequest,
  });

  final PgInviteStatus status;
  final Library? library;
  final User? user;

  /// Every active bed of the PG, with its room and rent.
  final List<BedOption> beds;

  /// Active and reserved stays at this PG, reused by the bed request screen.
  /// Null when rooms or beds failed to load, so that screen fetches again.
  final List<Membership>? occupied;

  /// This resident's open request at this PG, if any.
  final Membership? pendingRequest;

  /// Beds that no active, reserved or pending stay holds right now.
  int get freeBedCount {
    final taken = BedAvailability.takenBedIds(occupied ?? const []);
    return beds.where((b) => BedAvailability.isFree(b, taken)).length;
  }

  /// Owners cannot request a bed in a PG.
  bool get isOwner => user?.role == UserRole.owner;

  @override
  List<Object?> get props => [
    status,
    library,
    user,
    beds,
    occupied,
    pendingRequest,
  ];
}
