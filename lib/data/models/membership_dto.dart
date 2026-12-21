import 'package:cloud_firestore/cloud_firestore.dart';

/// Data Transfer Object for Membership entity.
class MembershipDto {
  const MembershipDto({
    required this.id,
    required this.libraryId,
    required this.plan,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.phoneNumber,
    this.userId,
    this.studentName,
    this.roomId,
    this.bedId,
    this.bedLabel,
    this.monthlyRent,
    this.createdAt,
    this.paymentMethod,
    this.paymentStatus,
    this.paymentBreakdown,
    this.upiTransactionId,
    this.assignedByOwner,
    this.customDurationDays,
    this.customDurationMonths,
    this.cancelledAt,
    this.cancelledBedId,
    this.cancelledBedLabel,
  });

  final String id;

  /// User ID - nullable for unregistered members.
  final String? userId;

  /// Student name - optional, used for unregistered students.
  final String? studentName;
  final String libraryId;
  final String plan;
  final Timestamp startDate;
  final Timestamp endDate;
  final String status;

  /// Phone number - always required.
  final String phoneNumber;
  final String? roomId;
  final String? bedId;
  final String? bedLabel;
  final double? monthlyRent;
  final Timestamp? createdAt;

  /// Payment method: 'online', 'cash', or 'upi'.
  final String? paymentMethod;

  /// Payment status: 'pending', 'markedPaid', or 'autoPaid'.
  final String? paymentStatus;

  /// Payment breakdown for partial payments.
  /// Map with keys: amountPaid, amountRemaining, notes
  final Map<String, dynamic>? paymentBreakdown;
  final String? upiTransactionId;

  /// Whether assigned by owner without student login.
  final bool? assignedByOwner;

  /// Custom duration in days (optional).
  final int? customDurationDays;

  /// Custom duration in months (optional).
  final int? customDurationMonths;

  /// Cancellation details (absent on memberships that were never cancelled).
  final Timestamp? cancelledAt;
  final String? cancelledBedId;
  final String? cancelledBedLabel;

  factory MembershipDto.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return MembershipDto(
      id: doc.id,
      userId: data['userId'] as String?,
      studentName: data['studentName'] as String?,
      libraryId: data['libraryId'] as String,
      plan: data['plan'] as String,
      startDate: data['startDate'] as Timestamp,
      endDate: data['endDate'] as Timestamp,
      status: data['status'] as String,
      phoneNumber: data['phoneNumber'] as String? ?? '',
      roomId: data['roomId'] as String?,
      bedId: data['bedId'] as String?,
      bedLabel: data['bedLabel'] as String?,
      monthlyRent: (data['monthlyRent'] as num?)?.toDouble(),
      createdAt: data['createdAt'] as Timestamp?,
      paymentMethod: data['paymentMethod'] as String?,
      paymentStatus: data['paymentStatus'] as String?,
      paymentBreakdown: data['paymentBreakdown'] as Map<String, dynamic>?,
      upiTransactionId: data['upiTransactionId'] as String?,
      assignedByOwner: data['assignedByOwner'] as bool? ?? false,
      customDurationDays: data['customDurationDays'] as int?,
      customDurationMonths: data['customDurationMonths'] as int?,
      cancelledAt: data['cancelledAt'] as Timestamp?,
      cancelledBedId: data['cancelledBedId'] as String?,
      cancelledBedLabel: data['cancelledBedLabel'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    final map = <String, dynamic>{
      'libraryId': libraryId,
      'plan': plan,
      'startDate': startDate,
      'endDate': endDate,
      'status': status,
      'phoneNumber': phoneNumber,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
    if (roomId != null) map['roomId'] = roomId;
    if (bedId != null) map['bedId'] = bedId;
    if (bedLabel != null) map['bedLabel'] = bedLabel;
    if (monthlyRent != null) map['monthlyRent'] = monthlyRent;
    // Only include userId if it's not null (for unregistered memberships)
    if (userId != null) {
      map['userId'] = userId;
    }
    if (studentName != null && studentName!.isNotEmpty) {
      map['studentName'] = studentName;
    }
    if (paymentMethod != null) {
      map['paymentMethod'] = paymentMethod;
    }
    if (paymentStatus != null) {
      map['paymentStatus'] = paymentStatus;
    }
    if (upiTransactionId != null) {
      map['upiTransactionId'] = upiTransactionId;
    }
    if (paymentBreakdown != null) {
      map['paymentBreakdown'] = paymentBreakdown;
    }
    if (assignedByOwner == true) {
      map['assignedByOwner'] = assignedByOwner;
    }
    if (customDurationDays != null) {
      map['customDurationDays'] = customDurationDays;
    }
    if (customDurationMonths != null) {
      map['customDurationMonths'] = customDurationMonths;
    }
    if (cancelledAt != null) map['cancelledAt'] = cancelledAt;
    if (cancelledBedId != null) map['cancelledBedId'] = cancelledBedId;
    if (cancelledBedLabel != null) {
      map['cancelledBedLabel'] = cancelledBedLabel;
    }
    return map;
  }

  static const String collectionName = 'memberships';
}
