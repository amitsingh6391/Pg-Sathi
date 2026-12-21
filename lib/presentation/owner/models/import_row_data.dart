import 'package:equatable/equatable.dart';

import '../../../domain/entities/membership.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/payment.dart';

/// Represents a single row of data parsed from Excel for bulk import.
class ImportRowData extends Equatable {
  const ImportRowData({
    required this.rowIndex,
    required this.studentName,
    required this.phone,
    required this.roomNumber,
    required this.bedNumber,
    required this.startDate,
    required this.endDate,
    required this.amount,
    required this.plan,
    required this.paymentMode,
    this.email,
    this.validationErrors = const [],
  });

  /// Original row index in Excel (for error reporting).
  final int rowIndex;

  /// Student name.
  final String studentName;

  /// Phone number (unique identifier).
  final String phone;

  /// Room number as typed in Excel (e.g., "101", "G-2").
  final String roomNumber;

  /// Bed number inside the room as typed in Excel (e.g., "1", "2").
  final String bedNumber;

  /// Membership start date.
  final DateTime startDate;

  /// Membership end date.
  final DateTime endDate;

  /// Payment amount.
  final double amount;

  /// Membership plan type.
  final MembershipPlan plan;

  /// Payment mode.
  final PaymentMode paymentMode;

  /// Optional email.
  final String? email;

  /// List of validation errors for this row.
  final List<String> validationErrors;

  /// Whether this row has validation errors.
  bool get hasErrors => validationErrors.isNotEmpty;

  /// Whether this row is valid for import.
  bool get isValid => !hasErrors;

  ImportRowData copyWith({
    int? rowIndex,
    String? studentName,
    String? phone,
    String? roomNumber,
    String? bedNumber,
    DateTime? startDate,
    DateTime? endDate,
    double? amount,
    MembershipPlan? plan,
    PaymentMode? paymentMode,
    String? email,
    List<String>? validationErrors,
  }) {
    return ImportRowData(
      rowIndex: rowIndex ?? this.rowIndex,
      studentName: studentName ?? this.studentName,
      phone: phone ?? this.phone,
      roomNumber: roomNumber ?? this.roomNumber,
      bedNumber: bedNumber ?? this.bedNumber,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      amount: amount ?? this.amount,
      plan: plan ?? this.plan,
      paymentMode: paymentMode ?? this.paymentMode,
      email: email ?? this.email,
      validationErrors: validationErrors ?? this.validationErrors,
    );
  }

  /// Bed label shown in the app, e.g. "Room 101 · Bed 2".
  String get bedLabel => bedLabelFor(roomNumber, bedNumber);

  @override
  List<Object?> get props => [
    rowIndex,
    studentName,
    phone,
    roomNumber,
    bedNumber,
    startDate,
    endDate,
    amount,
    plan,
    paymentMode,
    email,
    validationErrors,
  ];
}

/// Result of processing a single import row.
class ImportRowResult extends Equatable {
  const ImportRowResult({
    required this.rowIndex,
    required this.phone,
    required this.status,
    this.message,
    this.studentId,
    this.membershipId,
    this.isStudentCreated = false,
  });

  final int rowIndex;
  final String phone;
  final ImportStatus status;
  final String? message;
  final String? studentId;
  final String? membershipId;
  final bool isStudentCreated;

  @override
  List<Object?> get props => [
    rowIndex,
    phone,
    status,
    message,
    studentId,
    membershipId,
    isStudentCreated,
  ];
}

/// Status of an import row.
enum ImportStatus {
  /// Successfully imported.
  success,

  /// Skipped (e.g., bed already occupied).
  skipped,

  /// Failed to import.
  failed,
}

/// Summary of bulk import results.
class ImportSummary extends Equatable {
  const ImportSummary({
    required this.totalRows,
    required this.successCount,
    required this.skippedCount,
    required this.failedCount,
    required this.studentsCreated,
    required this.studentsReused,
    required this.results,
  });

  final int totalRows;
  final int successCount;
  final int skippedCount;
  final int failedCount;
  final int studentsCreated;
  final int studentsReused;
  final List<ImportRowResult> results;

  @override
  List<Object?> get props => [
    totalRows,
    successCount,
    skippedCount,
    failedCount,
    studentsCreated,
    studentsReused,
    results,
  ];
}
