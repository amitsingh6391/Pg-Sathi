import 'package:equatable/equatable.dart';

/// Represents an admin follow-up note for an owner.
class OwnerNote extends Equatable {
  const OwnerNote({
    required this.id,
    required this.ownerId,
    required this.adminId,
    required this.note,
    this.followUpDate,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String adminId;
  final String note;

  /// Day the owner should be called back. Null when no call is scheduled.
  final DateTime? followUpDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [
    id,
    ownerId,
    adminId,
    note,
    followUpDate,
    createdAt,
    updatedAt,
  ];

  OwnerNote copyWith({
    String? note,
    DateTime? followUpDate,
    bool clearFollowUpDate = false,
    DateTime? updatedAt,
  }) {
    return OwnerNote(
      id: id,
      ownerId: ownerId,
      adminId: adminId,
      note: note ?? this.note,
      followUpDate: clearFollowUpDate
          ? null
          : (followUpDate ?? this.followUpDate),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
