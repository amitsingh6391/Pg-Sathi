import '../../domain/repositories/notification_repository.dart';

/// Service for sending membership-related push notifications.
/// Handles notifications for payments, bed assignments, and bed changes.
class MembershipNotificationService {
  const MembershipNotificationService({required this.notificationRepository});

  final NotificationRepository notificationRepository;

  /// Notifies the library owner when a student marks payment as done.
  /// Called when student marks UPI payment as paid.
  Future<void> notifyOwnerPaymentMarkedDone({
    required String ownerId,
    required String studentName,
    required double amount,
    required String membershipId,
    required String libraryId,
  }) async {
    try {
      await notificationRepository.sendNotificationToUser(
        userId: ownerId,
        title: '💰 Payment Marked as Done',
        body:
            '$studentName has marked payment of ₹${amount.toStringAsFixed(0)} as done. Please verify.',
        data: {
          'type': 'payment_marked_done',
          'membershipId': membershipId,
          'libraryId': libraryId,
          'studentName': studentName,
          'amount': amount.toString(),
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the library owner when a student initiates a payment (cash or UPI).
  /// Called when student initiates payment (for current or upcoming membership).
  Future<void> notifyOwnerCashPaymentInitiated({
    required String ownerId,
    required String studentName,
    required double amount,
    required String membershipId,
    required String libraryId,
    required bool isUpcomingPlan,
    String paymentMode = 'cash',
  }) async {
    try {
      final planType = isUpcomingPlan ? 'upcoming plan' : 'membership';
      final paymentType = paymentMode == 'upi' ? 'UPI' : 'Cash';
      await notificationRepository.sendNotificationToUser(
        userId: ownerId,
        title: '💰 $paymentType Payment Initiated',
        body:
            '$studentName has initiated $paymentType payment of ₹${amount.toStringAsFixed(0)} for $planType. Please approve.',
        data: {
          'type': 'payment_initiated',
          'membershipId': membershipId,
          'libraryId': libraryId,
          'studentName': studentName,
          'amount': amount.toString(),
          'isUpcomingPlan': isUpcomingPlan.toString(),
          'paymentMode': paymentMode,
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the student when their payment is approved by the owner.
  /// Called when owner approves cash or UPI payment.
  Future<void> notifyStudentPaymentApproved({
    required String studentId,
    required String libraryName,
    required double amount,
    required String membershipId,
  }) async {
    try {
      await notificationRepository.sendNotificationToUser(
        userId: studentId,
        title: '✅ Payment Approved!',
        body:
            'Your payment of ₹${amount.toStringAsFixed(0)} for $libraryName has been approved.',
        data: {
          'type': 'payment_approved',
          'membershipId': membershipId,
          'libraryName': libraryName,
          'amount': amount.toString(),
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the student when a bed is assigned to them by the owner.
  Future<void> notifyStudentBedAssigned({
    required String studentId,
    required String libraryName,
    required String bedLabel,
    required String membershipId,
    required bool isActive,
  }) async {
    try {
      final statusMessage = isActive
          ? 'Your bed is now active.'
          : 'Please complete payment to activate.';

      await notificationRepository.sendNotificationToUser(
        userId: studentId,
        title: '🛏️ Bed Assigned!',
        body:
            'You have been assigned $bedLabel at $libraryName. $statusMessage',
        data: {
          'type': 'bed_assigned',
          'membershipId': membershipId,
          'libraryName': libraryName,
          'bedLabel': bedLabel,
          'isActive': isActive.toString(),
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the student when their bed is activated by the owner.
  Future<void> notifyStudentBedActivated({
    required String studentId,
    required String libraryName,
    required String bedLabel,
    required String membershipId,
  }) async {
    try {
      await notificationRepository.sendNotificationToUser(
        userId: studentId,
        title: '🎉 Bed Activated!',
        body: 'Your $bedLabel at $libraryName is now active. Welcome!',
        data: {
          'type': 'bed_activated',
          'membershipId': membershipId,
          'libraryName': libraryName,
          'bedLabel': bedLabel,
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the student when their bed is changed by the owner.
  Future<void> notifyStudentBedChanged({
    required String studentId,
    required String libraryName,
    required String oldBedLabel,
    required String newBedLabel,
    required String membershipId,
  }) async {
    try {
      await notificationRepository.sendNotificationToUser(
        userId: studentId,
        title: '🔄 Bed Changed',
        body:
            'Your bed at $libraryName has been changed from $oldBedLabel to $newBedLabel.',
        data: {
          'type': 'bed_changed',
          'membershipId': membershipId,
          'libraryName': libraryName,
          'oldBedLabel': oldBedLabel,
          'newBedLabel': newBedLabel,
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the student when their payment is rejected by the owner.
  Future<void> notifyStudentPaymentRejected({
    required String studentId,
    required String libraryName,
    required double amount,
    required String membershipId,
    String? reason,
  }) async {
    try {
      final reasonText = reason != null && reason.isNotEmpty
          ? ' Reason: $reason'
          : '';

      await notificationRepository.sendNotificationToUser(
        userId: studentId,
        title: '❌ Payment Rejected',
        body:
            'Your payment of ₹${amount.toStringAsFixed(0)} for $libraryName was rejected.$reasonText',
        data: {
          'type': 'payment_rejected',
          'membershipId': membershipId,
          'libraryName': libraryName,
          'amount': amount.toString(),
          if (reason != null) 'reason': reason,
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the PG owner when a resident requests a bed.
  Future<void> notifyOwnerBedRequestSubmitted({
    required String ownerId,
    required String studentName,
    required String libraryName,
    required String? bedLabel,
    required String membershipId,
  }) async {
    try {
      final bedText = (bedLabel == null || bedLabel.trim().isEmpty)
          ? 'a bed'
          : bedLabel;
      await notificationRepository.sendNotificationToUser(
        userId: ownerId,
        title: 'New bed request',
        body:
            '$studentName has requested $bedText at $libraryName. Please review.',
        data: {
          'type': 'bed_request_submitted',
          'membershipId': membershipId,
          'libraryName': libraryName,
          'studentName': studentName,
          if (bedLabel != null) 'bedLabel': bedLabel,
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the resident when their bed request is approved.
  Future<void> notifyStudentBedRequestApproved({
    required String studentId,
    required String libraryName,
    required String? bedLabel,
    required String membershipId,
  }) async {
    try {
      final bedText = (bedLabel == null || bedLabel.trim().isEmpty)
          ? 'your bed'
          : bedLabel;
      await notificationRepository.sendNotificationToUser(
        userId: studentId,
        title: 'Bed request approved',
        body:
            'Your request for $bedText at $libraryName has been approved. Your stay is now active.',
        data: {
          'type': 'bed_request_approved',
          'membershipId': membershipId,
          'libraryName': libraryName,
          if (bedLabel != null) 'bedLabel': bedLabel,
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }

  /// Notifies the resident when their bed request is rejected.
  Future<void> notifyStudentBedRequestRejected({
    required String studentId,
    required String libraryName,
    required String membershipId,
    String? reason,
  }) async {
    try {
      final reasonText = reason != null && reason.trim().isNotEmpty
          ? ' Reason: ${reason.trim()}'
          : '';
      await notificationRepository.sendNotificationToUser(
        userId: studentId,
        title: 'Bed request declined',
        body: 'Your bed request for $libraryName was declined.$reasonText',
        data: {
          'type': 'bed_request_rejected',
          'membershipId': membershipId,
          'libraryName': libraryName,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
    } catch (_) {
      // Silent failure - notification is non-critical
    }
  }
}
