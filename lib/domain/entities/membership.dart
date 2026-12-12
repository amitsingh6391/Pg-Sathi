import 'package:equatable/equatable.dart';

import 'payment.dart';
import 'payment_breakdown.dart';

/// A resident's stay in one bed of a PG.
///
/// A bed holds at most one active or reserved stay at a time. The rent comes
/// from the bed: [monthlyRent] is the rent agreed when the stay was assigned.
/// Supports registered users (with userId) and unregistered members (phone-only).
class Membership extends Equatable {
  const Membership({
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
    this.paymentStatus = MembershipPaymentStatus.pending,
    this.paymentBreakdown,
    this.upiTransactionId,
    this.assignedByOwner = false,
    this.customDurationDays,
    this.customDurationMonths,
    this.cancelledAt,
    this.cancelledBedId,
    this.cancelledBedLabel,
  });

  final String id;

  /// User ID - nullable for unregistered members (assigned by phone number only).
  /// When student logs in later, this gets populated via sync.
  final String? userId;

  /// Student name - optional, used for unregistered students assigned by owner.
  /// When student registers, this is replaced by their actual name from user profile.
  final String? studentName;
  final String libraryId;
  final MembershipPlan plan;
  final DateTime startDate;
  final DateTime endDate;
  final MembershipStatus status;

  /// Phone number - always required for membership assignment.
  /// Used to link unregistered memberships when student logs in.
  final String phoneNumber;

  /// Room the bed belongs to (PgRoom id).
  final String? roomId;

  /// Bed the stay is assigned to (PgBed id). Occupancy conflicts use this.
  final String? bedId;

  /// Human readable bed name for lists, e.g. "101 · Bed 2".
  final String? bedLabel;

  /// Monthly rent agreed for this stay, taken from the bed at assignment.
  final double? monthlyRent;
  final DateTime? createdAt;

  /// Payment method chosen during assignment (cash/upi).
  final PaymentMode? paymentMethod;

  /// Payment status for this membership.
  /// - pending: Awaiting payment/approval
  /// - markedPaid: Owner marked cash/UPI as received
  /// - autoPaid: Online payment succeeded automatically
  final MembershipPaymentStatus paymentStatus;

  /// Payment breakdown for partial payments.
  /// If null, full payment is expected/assumed.
  final PaymentBreakdown? paymentBreakdown;

  /// UPI reference (UTR) the resident entered when requesting a bed.
  final String? upiTransactionId;

  /// Whether this membership was assigned by owner without student login.
  final bool assignedByOwner;

  /// Whether this stay holds a bed.
  bool get hasBed => bedId != null && bedId!.isNotEmpty;

  /// Checks if membership is currently active.
  bool isActive(DateTime currentDate) {
    final currentDateOnly = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day,
    );
    final startDateOnly = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);
    return status == MembershipStatus.active &&
        !currentDateOnly.isBefore(startDateOnly) &&
        !currentDateOnly.isAfter(endDateOnly);
  }

  /// Checks if membership has expired.
  /// A membership expires only if the current date is AFTER the end date.
  /// If the current date equals the end date, it's still valid for that day.
  bool isExpired(DateTime currentDate) {
    final currentDateOnly = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day,
    );
    final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);
    return currentDateOnly.isAfter(endDateOnly);
  }

  /// Days remaining in membership.
  int daysRemaining(DateTime currentDate) {
    if (isExpired(currentDate)) return 0;
    final currentDateOnly = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day,
    );
    final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);
    return endDateOnly.difference(currentDateOnly).inDays;
  }

  /// Checks if this is an unregistered membership (no userId yet).
  bool get isUnregistered => userId == null;

  /// Whether this stay has partial payment.
  bool get hasPartialPayment => paymentBreakdown?.isPartial ?? false;

  /// Custom duration in days (optional, for flexible membership periods).
  /// If set, overrides plan.durationInDays.
  final int? customDurationDays;

  /// Custom duration in months (optional, for flexible membership periods).
  /// If set, used to calculate duration alongside or instead of customDurationDays.
  final int? customDurationMonths;

  /// When the stay was cancelled (null if never cancelled). Legacy cancelled
  /// records may not have it; fall back to [createdAt] when sorting.
  final DateTime? cancelledAt;

  /// Bed the stay was on when it was cancelled. [bedId] is cleared on cancel
  /// so the bed is freed; this keeps the Cancelled tab able to show it.
  final String? cancelledBedId;

  /// Bed label captured at cancellation (e.g. "101 · Bed 2").
  final String? cancelledBedLabel;

  /// Gets the effective duration in days for this membership.
  /// Uses custom duration if available, otherwise falls back to plan duration.
  int get effectiveDurationInDays {
    if (customDurationMonths != null && customDurationMonths! > 0) {
      // Approximate: 1 month = 30 days
      return customDurationMonths! * 30;
    }
    if (customDurationDays != null && customDurationDays! > 0) {
      return customDurationDays!;
    }
    return plan.durationInDays;
  }

  /// True when assignment used a custom duration override (days or months).
  bool get hasCustomDuration =>
      (customDurationMonths != null && customDurationMonths! > 0) ||
      (customDurationDays != null && customDurationDays! > 0);

  /// Short label for lists/cards: custom duration when set, else [plan.displayLabel].
  String get planDisplayLabel {
    if (customDurationMonths != null && customDurationMonths! > 0) {
      final m = customDurationMonths!;
      return m == 1 ? '1 month (custom)' : '$m months (custom)';
    }
    if (customDurationDays != null && customDurationDays! > 0) {
      final d = customDurationDays!;
      return d == 1 ? '1 day (custom)' : '$d days (custom)';
    }
    return plan.displayLabel;
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    studentName,
    libraryId,
    plan,
    startDate,
    endDate,
    status,
    phoneNumber,
    roomId,
    bedId,
    bedLabel,
    monthlyRent,
    createdAt,
    paymentMethod,
    paymentStatus,
    paymentBreakdown,
    upiTransactionId,
    assignedByOwner,
    customDurationDays,
    customDurationMonths,
    cancelledAt,
    cancelledBedId,
    cancelledBedLabel,
  ];

  Membership copyWith({
    String? id,
    String? userId,
    String? studentName,
    String? libraryId,
    MembershipPlan? plan,
    DateTime? startDate,
    DateTime? endDate,
    MembershipStatus? status,
    String? phoneNumber,
    String? roomId,
    String? bedId,
    String? bedLabel,
    double? monthlyRent,
    DateTime? createdAt,
    PaymentMode? paymentMethod,
    MembershipPaymentStatus? paymentStatus,
    PaymentBreakdown? paymentBreakdown,
    String? upiTransactionId,
    bool? assignedByOwner,
    int? customDurationDays,
    int? customDurationMonths,
    DateTime? cancelledAt,
    String? cancelledBedId,
    String? cancelledBedLabel,
  }) {
    return Membership(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      studentName: studentName ?? this.studentName,
      libraryId: libraryId ?? this.libraryId,
      plan: plan ?? this.plan,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      roomId: roomId ?? this.roomId,
      bedId: bedId ?? this.bedId,
      bedLabel: bedLabel ?? this.bedLabel,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      createdAt: createdAt ?? this.createdAt,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentBreakdown: paymentBreakdown ?? this.paymentBreakdown,
      upiTransactionId: upiTransactionId ?? this.upiTransactionId,
      assignedByOwner: assignedByOwner ?? this.assignedByOwner,
      customDurationDays: customDurationDays ?? this.customDurationDays,
      customDurationMonths: customDurationMonths ?? this.customDurationMonths,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelledBedId: cancelledBedId ?? this.cancelledBedId,
      cancelledBedLabel: cancelledBedLabel ?? this.cancelledBedLabel,
    );
  }

  /// Marks membership as expired.
  Membership expire() {
    return copyWith(status: MembershipStatus.expired);
  }

  /// Releases the bed so it no longer counts as occupied (used when an
  /// expired or cancelled stay is reassigned).
  Membership clearBed() {
    return Membership(
      id: id,
      userId: userId,
      studentName: studentName,
      libraryId: libraryId,
      plan: plan,
      startDate: startDate,
      endDate: endDate,
      status: status,
      phoneNumber: phoneNumber,
      roomId: null,
      bedId: null,
      bedLabel: null,
      monthlyRent: monthlyRent,
      createdAt: createdAt,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus,
      paymentBreakdown: paymentBreakdown,
      upiTransactionId: upiTransactionId,
      assignedByOwner: assignedByOwner,
      customDurationDays: customDurationDays,
      customDurationMonths: customDurationMonths,
    );
  }

  /// Cancels membership (early exit), releases its bed, and records which bed
  /// it was on so the Cancelled tab can still show it.
  Membership cancel({DateTime? at}) {
    return clearBed().copyWith(
      status: MembershipStatus.cancelled,
      cancelledAt: at ?? DateTime.now(),
      cancelledBedId: bedId,
      cancelledBedLabel: bedLabel,
    );
  }

  /// Activates membership after successful payment.
  Membership activate() {
    return copyWith(status: MembershipStatus.active);
  }

  /// Checks if membership is pending payment.
  bool get isPendingPayment => status == MembershipStatus.pendingPayment;

  /// Whether this membership can still have its bed, dates, or student name
  /// updated by the owner.
  ///
  /// Editable when the membership is currently in flight — either already
  /// [MembershipStatus.active], [MembershipStatus.pendingPayment] (bed reserved,
  /// awaiting cash/UPI approval) or [MembershipStatus.pendingApproval].
  /// Terminal states (expired, cancelled, suspended) are excluded: those flows
  /// should renew or reassign instead of mutating in place.
  bool get isEditable =>
      status == MembershipStatus.active ||
      status == MembershipStatus.pendingPayment ||
      status == MembershipStatus.pendingApproval;

  /// Approves a resident's bed request (pendingApproval -> active).
  Membership approve() => copyWith(status: MembershipStatus.active);

  /// Whether this is a resident bed request awaiting owner approval.
  bool get isPendingApproval => status == MembershipStatus.pendingApproval;

  /// Whether this stay reserves its bed while payment is pending.
  bool get hasBedReserved =>
      hasBed && status == MembershipStatus.pendingPayment;

  /// Links this unregistered membership to a user ID.
  /// Called when student logs in and phone number matches.
  Membership linkToUser(String userId) {
    return copyWith(userId: userId);
  }

  /// Marks payment as received (for cash/UPI).
  Membership markPaymentReceived() {
    return copyWith(
      paymentStatus: MembershipPaymentStatus.markedPaid,
      status: MembershipStatus.active,
    );
  }

  /// Checks if payment is marked as received (cash/UPI approved).
  bool get isPaymentMarkedReceived =>
      paymentStatus == MembershipPaymentStatus.markedPaid;

  /// Checks if payment is pending approval.
  bool get isPaymentPendingApproval =>
      paymentStatus == MembershipPaymentStatus.pending &&
      (paymentMethod == PaymentMode.cash || paymentMethod == PaymentMode.upi);

  /// Checks if the bed should be counted as occupied.
  /// Only counts if payment is marked received or auto-paid (razorpay).
  bool shouldCountAsOccupied(DateTime currentDate) {
    if (!isActive(currentDate) && status != MembershipStatus.pendingPayment) {
      return false;
    }
    // For pendingPayment status, only count if payment is marked received
    if (status == MembershipStatus.pendingPayment) {
      return paymentStatus == MembershipPaymentStatus.markedPaid ||
          paymentStatus == MembershipPaymentStatus.autoPaid;
    }
    return true;
  }
}

/// Payment status for membership.
/// Tracks payment state separately from membership status.
enum MembershipPaymentStatus {
  /// Awaiting payment or owner approval.
  pending,

  /// Owner marked cash/UPI as received.
  markedPaid,

  /// Online payment succeeded automatically.
  autoPaid,
}

/// Membership plan types.
enum MembershipPlan { daily, weekly, monthly, quarterly, yearly }

/// Membership status.
/// - pendingPayment: Bed reserved, awaiting payment
/// - pendingApproval: Resident-submitted bed request awaiting owner approval
/// - active: Payment complete, membership active
/// - expired: Membership period ended
/// - cancelled: Cancelled by owner/student
/// - suspended: Temporarily suspended (e.g., for payment issues)
enum MembershipStatus {
  pendingPayment,
  active,
  expired,
  cancelled,
  suspended,

  /// Resident requested a bed (e.g. via the PG QR); owner must approve/reject.
  pendingApproval,
}

/// Extension for plan duration calculation.
extension MembershipPlanExtension on MembershipPlan {
  int get durationInDays {
    switch (this) {
      case MembershipPlan.daily:
        return 1;
      case MembershipPlan.weekly:
        return 7;
      case MembershipPlan.monthly:
        return 30;
      case MembershipPlan.quarterly:
        return 90;
      case MembershipPlan.yearly:
        return 365;
    }
  }

  /// Display label for the plan (shows plan name, not duration).
  String get displayLabel {
    switch (this) {
      case MembershipPlan.daily:
        return 'Daily';
      case MembershipPlan.weekly:
        return 'Weekly';
      case MembershipPlan.monthly:
        return 'Monthly';
      case MembershipPlan.quarterly:
        return 'Quarterly';
      case MembershipPlan.yearly:
        return 'Yearly';
    }
  }

  /// Display label with duration (e.g., "Monthly (30 Days)").
  String get displayLabelWithDuration {
    switch (this) {
      case MembershipPlan.daily:
        return 'Daily (1 Day)';
      case MembershipPlan.weekly:
        return 'Weekly (7 Days)';
      case MembershipPlan.monthly:
        return 'Monthly (30 Days)';
      case MembershipPlan.quarterly:
        return 'Quarterly (90 Days)';
      case MembershipPlan.yearly:
        return 'Yearly (365 Days)';
    }
  }
}
