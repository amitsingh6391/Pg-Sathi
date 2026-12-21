import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../domain/entities/library.dart';
import '../../../../domain/entities/payment.dart';
import '../../../../domain/entities/payment_breakdown.dart';
import '../../../../domain/repositories/membership_repository.dart';
import '../../../../domain/repositories/notification_repository.dart';
import '../../../../domain/usecases/get_occupied_beds.dart';
import '../../../../domain/usecases/mark_payment_received.dart';
import '../../../../domain/usecases/send_payment_reminder.dart';
import '../../../auth/cubit/phone_auth_cubit.dart';
import '../../cubit/occupied_seats_cubit.dart';
import 'convert_payment_bottom_sheet.dart';
import 'occupied_seats_actions.dart'
    show calculateFullPaymentAmount, showOccupiedBedsSnackBar;
import 'reminder_dialog.dart' show showReminderBottomSheet;
import 'reminder_whatsapp_helper.dart' show ReminderType;

// ---------------------------------------------------------------------------
// Convert pending / mark payment
// ---------------------------------------------------------------------------

/// Shows the convert-to-active payment bottom sheet.
void showConvertPendingDialog(
  BuildContext context, {
  required OccupiedBedInfo bedInfo,
  required void Function(String message, {required bool isError}) onSnackBar,
  required void Function(
    OccupiedBedInfo bedInfo,
    String ownerId, {
    double? amountPaid,
    bool isPartial,
    String? notes,
    double discount,
    required PaymentMode paymentMethod,
  })
  onExecute,
}) {
  final membership = bedInfo.membership;
  final fullAmount = calculateFullPaymentAmount(membership);
  final existingPaid = membership.paymentBreakdown?.amountPaid ?? 0.0;
  final existingRemaining = membership.paymentBreakdown?.amountRemaining ?? 0.0;
  final existingDiscount = membership.paymentBreakdown?.discount ?? 0.0;
  final hasExistingPartial = membership.hasPartialPayment;

  final owner = context.read<PhoneAuthCubit>().state.currentUser;
  if (owner == null) {
    onSnackBar('Owner not found', isError: true);
    return;
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => ConvertPaymentBottomSheet(
      bedInfo: bedInfo,
      fullAmount: fullAmount,
      existingPaid: existingPaid,
      existingRemaining: existingRemaining,
      existingDiscount: existingDiscount,
      hasExistingPartial: hasExistingPartial,
      onConvert: (amountPaid, isPartial, notes, discount, paymentMethod) {
        Navigator.of(sheetContext).pop();
        onExecute(
          bedInfo,
          owner.id,
          amountPaid: amountPaid,
          isPartial: isPartial,
          notes: notes,
          discount: discount,
          paymentMethod: paymentMethod,
        );
      },
    ),
  );
}

/// Executes the payment conversion: updates breakdown, marks payment received.
Future<void> executeConvertPending(
  BuildContext context, {
  required OccupiedBedInfo bedInfo,
  required String ownerId,
  required OccupiedSeatsCubit cubit,
  required void Function(String message, {required bool isError}) onSnackBar,
  double? amountPaid,
  bool isPartial = false,
  String? notes,
  double discount = 0.0,
  required PaymentMode paymentMethod,
}) async {
  onSnackBar('Processing...', isError: false);

  final hasExistingPartial = bedInfo.membership.hasPartialPayment;
  final fullAmount = calculateFullPaymentAmount(bedInfo.membership);
  final finalAmount = (fullAmount - discount).clamp(0.0, double.infinity);

  final existingPaid = bedInfo.membership.paymentBreakdown?.amountPaid ?? 0.0;

  double cumulativeAmountPaid;
  if (hasExistingPartial && amountPaid != null) {
    cumulativeAmountPaid = existingPaid + amountPaid;
  } else if (amountPaid != null) {
    cumulativeAmountPaid = amountPaid;
  } else {
    cumulativeAmountPaid = finalAmount;
  }

  final remainingAmount = (finalAmount - cumulativeAmountPaid).clamp(
    0.0,
    double.infinity,
  );

  final updatedMembership = bedInfo.membership.copyWith(
    paymentBreakdown: PaymentBreakdown(
      amountPaid: cumulativeAmountPaid,
      amountRemaining: remainingAmount,
      notes: notes,
      discount: discount,
    ),
    paymentMethod: paymentMethod,
  );

  final membershipRepo = sl<MembershipRepository>();
  final updateResult = await membershipRepo.updateMembership(updatedMembership);

  if (updateResult.isLeft()) {
    onSnackBar('Failed to update rent details', isError: true);
    return;
  }

  final useCase = sl<MarkPaymentReceived>();
  final result = await useCase(
    MarkPaymentReceivedParams(
      membershipId: bedInfo.membership.id,
      ownerId: ownerId,
    ),
  );

  result.fold(
    (failure) {
      onSnackBar(failure.message ?? 'Failed to activate stay', isError: true);
    },
    (markPaymentResult) {
      final invoiceNumber = markPaymentResult.invoice?.invoiceNumber;
      final hasNewPayment = markPaymentResult.payment.amount > 0;
      final message = isPartial
          ? (hasNewPayment && invoiceNumber != null
                ? 'Partial rent marked! Invoice #$invoiceNumber generated'
                : 'Rent breakdown updated successfully')
          : invoiceNumber != null
          ? 'Stay activated! Invoice #$invoiceNumber generated'
          : 'Stay activated successfully';
      onSnackBar(message, isError: false);
      cubit.refresh();
    },
  );
}

// ---------------------------------------------------------------------------
// Reminder
// ---------------------------------------------------------------------------

/// Shows the reminder bottom sheet with Push/WhatsApp options.
void sendOccupiedBedsReminder(
  BuildContext context, {
  required OccupiedBedInfo bedInfo,
  required Library library,
}) {
  final hasPartialPayment = bedInfo.membership.hasPartialPayment;
  final remaining = bedInfo.membership.paymentBreakdown?.amountRemaining ?? 0.0;
  final isPending = bedInfo.isReserved;

  String notificationTitle;
  String notificationBody;
  ReminderType reminderType;
  double? amount;

  if (isPending) {
    final fullAmount = calculateFullPaymentAmount(bedInfo.membership);
    notificationTitle = 'Rent Pending';
    notificationBody =
        'Your rent payment of ₹${fullAmount.toStringAsFixed(0)} is pending. Please complete the payment to activate your stay.';
    reminderType = ReminderType.pendingPayment;
    amount = fullAmount;
  } else if (hasPartialPayment) {
    notificationTitle = 'Rent Reminder';
    notificationBody =
        'You have a remaining rent balance of ₹${remaining.toStringAsFixed(0)}. Please complete your payment to keep your stay active.';
    reminderType = ReminderType.partialPayment;
    amount = remaining;
  } else {
    final isExpired = bedInfo.isExpired;
    final endDate = bedInfo.membership.endDate;
    final formattedDate = '${endDate.day}/${endDate.month}/${endDate.year}';

    notificationTitle = isExpired ? 'Stay Expired' : 'Stay Renewal Reminder';
    notificationBody = isExpired
        ? 'Your stay expired on $formattedDate. Please renew to continue your bed.'
        : 'Your stay is expiring soon. Please renew at your convenience to continue your bed.';
    reminderType = ReminderType.expiry;
    amount = null;
  }

  showReminderBottomSheet(
    context: context,
    bedInfo: bedInfo,
    library: library,
    notificationTitle: notificationTitle,
    notificationBody: notificationBody,
    amount: amount,
    reminderType: reminderType,
    onSendPushNotification: (editedBody) async {
      await executeSendReminder(
        context,
        bedInfo: bedInfo,
        bodyOverride: editedBody,
      );
    },
  );
}

/// Executes sending the push notification reminder.
Future<void> executeSendReminder(
  BuildContext context, {
  required OccupiedBedInfo bedInfo,
  String? bodyOverride,
}) async {
  if (bedInfo.membership.userId == null) {
    if (context.mounted) {
      showOccupiedBedsSnackBar(
        context,
        'No user associated with this stay',
        isError: true,
      );
    }
    return;
  }

  final hasPartialPayment = bedInfo.membership.hasPartialPayment;
  final isPending = bedInfo.isReserved;

  String notificationTitle;
  String notificationBody;
  Map<String, dynamic> notificationData;

  if (isPending) {
    final fullAmount = calculateFullPaymentAmount(bedInfo.membership);
    notificationTitle = 'Rent Pending';
    notificationBody =
        'Your rent payment of ₹${fullAmount.toStringAsFixed(0)} is pending. Please complete the payment to activate your stay.';
    notificationData = {
      'type': 'payment_reminder',
      'libraryId': bedInfo.membership.libraryId,
      'membershipId': bedInfo.membership.id,
      'isPending': true,
    };
  } else if (hasPartialPayment) {
    final useCase = sl<SendPaymentReminder>();
    final result = await useCase(
      SendPaymentReminderParams(membershipId: bedInfo.membership.id),
    );
    if (context.mounted) {
      result.fold(
        (failure) => showOccupiedBedsSnackBar(
          context,
          failure.message ?? 'Failed',
          isError: true,
        ),
        (_) => showOccupiedBedsSnackBar(
          context,
          'Reminder sent successfully',
          isError: false,
        ),
      );
    }
    return;
  } else {
    final isExpired = bedInfo.isExpired;
    final endDate = bedInfo.membership.endDate;
    final formattedDate = '${endDate.day}/${endDate.month}/${endDate.year}';

    notificationTitle = isExpired ? 'Stay Expired' : 'Stay Renewal Reminder';
    notificationBody = isExpired
        ? 'Your stay expired on $formattedDate. Please renew to continue your bed.'
        : 'Your stay is expiring soon. Please renew at your convenience to continue your bed.';
    notificationData = {
      'type': isExpired ? 'membership_expired' : 'membership_expiry_reminder',
      'libraryId': bedInfo.membership.libraryId,
      'membershipId': bedInfo.membership.id,
    };
  }

  final notificationRepository = sl<NotificationRepository>();
  final result = await notificationRepository.sendNotificationToUser(
    userId: bedInfo.membership.userId!,
    title: notificationTitle,
    body: bodyOverride ?? notificationBody,
    data: notificationData,
  );
  if (context.mounted) {
    result.fold(
      (failure) => showOccupiedBedsSnackBar(
        context,
        failure.message ?? 'Failed to send notification',
        isError: true,
      ),
      (_) => showOccupiedBedsSnackBar(
        context,
        'Reminder sent successfully',
        isError: false,
      ),
    );
  }
}
