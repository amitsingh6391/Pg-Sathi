import 'dart:developer';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/analytics_service.dart';
import '../../../domain/entities/membership.dart';
import '../../../domain/entities/payment.dart';
import '../../../domain/entities/pg_bed.dart';
import '../../../domain/entities/pg_room.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/repositories/invoice_repository.dart';
import '../../../domain/repositories/library_repository.dart';
import '../../../domain/repositories/membership_repository.dart';
import '../../../domain/repositories/payment_repository.dart';
import '../../../domain/repositories/room_repository.dart';
import '../../../domain/repositories/user_repository.dart';
import '../../../domain/room_setup/room_number_parser.dart';
import '../../../domain/usecases/generate_invoice.dart';
import '../../../domain/validators/import_validator.dart';
import '../../../data/services/excel_parser.dart';
import '../models/import_row_data.dart';
import 'bulk_import_state.dart';

/// Cubit for handling bulk import of students and memberships.
///
/// Flow:
/// 1. User picks Excel file
/// 2. Parse and validate rows
/// 3. Show preview with valid/invalid rows
/// 4. User confirms import
/// 5. Process each row: create student, membership, payment, invoice
/// 6. Show summary
class BulkImportCubit extends Cubit<BulkImportState> {
  BulkImportCubit({
    required this.userRepository,
    required this.membershipRepository,
    required this.roomRepository,
    required this.paymentRepository,
    required this.invoiceRepository,
    required this.libraryRepository,
    required this.generateInvoice,
    required this.analyticsService,
  }) : super(const BulkImportState());

  final UserRepository userRepository;
  final MembershipRepository membershipRepository;
  final RoomRepository roomRepository;
  final PaymentRepository paymentRepository;
  final InvoiceRepository invoiceRepository;
  final LibraryRepository libraryRepository;
  final GenerateInvoice generateInvoice;
  final AnalyticsService analyticsService;

  final _excelParser = ExcelParser();
  final _validator = ImportValidator();

  String? _libraryId;
  String? _ownerId;
  final _uuid = const Uuid();

  /// Rooms of the PG keyed by normalised room number.
  Map<String, PgRoom> _roomsByNumber = {};

  /// Beds of the PG keyed by "roomId|bedNumber".
  Map<String, PgBed> _bedsByRoomAndNumber = {};

  void initialize({required String libraryId, required String ownerId}) {
    _libraryId = libraryId;
    _ownerId = ownerId;
  }

  /// Loads the PG's rooms and beds so Excel rows can be matched to beds.
  /// Returns false when the inventory could not be loaded.
  Future<bool> _loadBedIndex() async {
    if (_libraryId == null) return false;

    final roomsResult = await roomRepository.getRoomsByLibrary(_libraryId!);
    final bedsResult = await roomRepository.getBedsByLibrary(_libraryId!);

    final rooms = roomsResult.fold<List<PgRoom>?>((failure) {
      log('BulkImportCubit: Failed to load rooms - ${failure.message}');
      return null;
    }, (rooms) => rooms);
    final beds = bedsResult.fold<List<PgBed>?>((failure) {
      log('BulkImportCubit: Failed to load beds - ${failure.message}');
      return null;
    }, (beds) => beds);
    if (rooms == null || beds == null) return false;

    _roomsByNumber = {
      for (final room in rooms.where((r) => r.isActive))
        RoomNumberParser.normalize(room.roomNumber): room,
    };
    final activeRoomIds = {for (final room in _roomsByNumber.values) room.id};
    _bedsByRoomAndNumber = {
      for (final bed in beds.where(
        (b) => b.isActive && activeRoomIds.contains(b.roomId),
      ))
        '${bed.roomId}|${_normalizeBedNumber(bed.bedNumber)}': bed,
    };
    return true;
  }

  Future<void> parseExcelFile(Uint8List bytes, String fileName) async {
    if (isClosed) return;
    emit(
      state.copyWith(
        status: BulkImportStatus.parsing,
        fileName: fileName,
        clearError: true,
      ),
    );

    await Future.delayed(const Duration(milliseconds: 20));

    final result = _excelParser.parse(bytes);

    if (result.hasError) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: BulkImportStatus.error,
          errorMessage: result.error,
        ),
      );
      return;
    }

    final validatedRows = _validator.validate(result.rows);
    final validRows = validatedRows.where((r) => r.isValid).toList();
    final invalidRows = validatedRows.where((r) => r.hasErrors).toList();

    if (isClosed) return;
    emit(
      state.copyWith(
        status: BulkImportStatus.preview,
        parsedRows: validatedRows,
        validRows: validRows,
        invalidRows: invalidRows,
      ),
    );
  }

  Future<void> startImport() async {
    if (_libraryId == null || _ownerId == null) {
      emit(
        state.copyWith(
          status: BulkImportStatus.error,
          errorMessage: 'PG not initialized',
        ),
      );
      return;
    }

    if (state.validRows.isEmpty) {
      emit(
        state.copyWith(
          status: BulkImportStatus.error,
          errorMessage: 'No valid rows to import',
        ),
      );
      return;
    }

    if (!await _loadBedIndex()) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: BulkImportStatus.error,
          errorMessage: 'Could not load rooms and beds. Try again.',
        ),
      );
      return;
    }

    if (isClosed) return;
    emit(
      state.copyWith(
        status: BulkImportStatus.importing,
        importProgress: 0,
        currentRowIndex: 0,
      ),
    );

    final results = <ImportRowResult>[];
    int successCount = 0;
    int skippedCount = 0;
    int failedCount = 0;
    int studentsCreated = 0;
    int studentsReused = 0;

    final totalRows = state.validRows.length;

    for (int i = 0; i < totalRows; i++) {
      final row = state.validRows[i];

      if (isClosed) return;
      emit(
        state.copyWith(currentRowIndex: i, importProgress: (i + 1) / totalRows),
      );

      final result = await _processRow(row);
      results.add(result);

      switch (result.status) {
        case ImportStatus.success:
          successCount++;
          if (result.isStudentCreated) {
            studentsCreated++;
          } else {
            studentsReused++;
          }
          break;
        case ImportStatus.skipped:
          skippedCount++;
          break;
        case ImportStatus.failed:
          failedCount++;
          break;
      }
    }

    final summary = ImportSummary(
      totalRows: totalRows,
      successCount: successCount,
      skippedCount: skippedCount,
      failedCount: failedCount,
      studentsCreated: studentsCreated,
      studentsReused: studentsReused,
      results: results,
    );

    if (isClosed) return;

    // Track successful bulk import
    if (successCount > 0) {
      analyticsService.trackBulkImportUsed(
        importType: 'students_memberships',
        recordCount: totalRows,
        success: true,
        additionalParams: {
          'success_count': successCount,
          'failed_count': failedCount,
          'skipped_count': skippedCount,
          'students_created': studentsCreated,
          'students_reused': studentsReused,
        },
      );
    }

    emit(
      state.copyWith(
        status: BulkImportStatus.complete,
        importSummary: summary,
        importProgress: 1.0,
      ),
    );
  }

  /// Processes a single import row.
  Future<ImportRowResult> _processRow(ImportRowData row) async {
    try {
      // 1. Find or create student by phone
      final studentResult = await _findOrCreateStudent(row);
      if (studentResult == null) {
        return ImportRowResult(
          rowIndex: row.rowIndex,
          phone: row.phone,
          status: ImportStatus.failed,
          message: 'Failed to create/find tenant',
        );
      }

      final (userId, studentCreated) = studentResult;

      // 2. Resolve the room and bed named in the row
      final bed = _findBed(row);
      if (bed == null) {
        return ImportRowResult(
          rowIndex: row.rowIndex,
          phone: row.phone,
          status: ImportStatus.failed,
          message:
              'Room ${row.roomNumber} bed ${row.bedNumber} not found in PG',
          studentId: userId,
        );
      }
      final room = _roomsByNumber[RoomNumberParser.normalize(row.roomNumber)]!;
      final bedLabel = bedLabelFor(room.roomNumber, bed.bedNumber);

      // 3. The bed must be free for the dates of this row
      final isBusy = await _isBedBusyFor(row, bed.id);
      if (isBusy) {
        return ImportRowResult(
          rowIndex: row.rowIndex,
          phone: row.phone,
          status: ImportStatus.skipped,
          message: '$bedLabel is already occupied for these dates',
          studentId: userId,
        );
      }

      // 4. Create membership on the bed (its rent is the bed's monthly rent)
      final membershipId = _uuid.v4();
      final membership = Membership(
        id: membershipId,
        userId: userId,
        studentName: row.studentName,
        libraryId: _libraryId!,
        plan: row.plan,
        startDate: row.startDate,
        endDate: row.endDate,
        status: MembershipStatus.active,
        phoneNumber: row.phone,
        roomId: room.id,
        bedId: bed.id,
        bedLabel: bedLabel,
        monthlyRent: bed.monthlyRent,
        createdAt: DateTime.now(),
        paymentMethod: row.paymentMode,
        paymentStatus: MembershipPaymentStatus.markedPaid,
        assignedByOwner: true,
      );

      final membershipResult = await membershipRepository.createMembership(
        membership,
      );
      if (membershipResult.isLeft()) {
        return ImportRowResult(
          rowIndex: row.rowIndex,
          phone: row.phone,
          status: ImportStatus.failed,
          message:
              'Failed to create stay: ${membershipResult.fold((l) => l.message, (r) => '')}',
          studentId: userId,
        );
      }

      // 6. Create payment record
      final paymentId = DateTime.now().millisecondsSinceEpoch.toString();
      final payment = row.paymentMode == PaymentMode.upi
          ? Payment.createUpiPayment(
              id: paymentId,
              membershipId: membershipId,
              userId: userId ?? '',
              libraryId: _libraryId!,
              amount: row.amount,
            ).approveUpiPayment(_ownerId!)
          : Payment.createCashPayment(
              id: paymentId,
              membershipId: membershipId,
              userId: userId ?? '',
              libraryId: _libraryId!,
              amount: row.amount,
            ).approveCashPayment(_ownerId!);

      final paymentResult = await paymentRepository.createPayment(payment);
      if (paymentResult.isLeft()) {
        log('BulkImportCubit: Payment creation failed for row ${row.rowIndex}');
      }

      // 7. Generate invoice
      if (row.amount > 0) {
        final invoiceResult = await generateInvoice(
          GenerateInvoiceParams(
            membershipId: membershipId,
            paymentId: paymentId,
            paymentDate: DateTime.now(),
            amountPaid: row.amount,
            currency: 'INR',
          ),
        );
        if (invoiceResult.isLeft()) {
          log(
            'BulkImportCubit: Invoice generation failed for row ${row.rowIndex}',
          );
        }
      }

      return ImportRowResult(
        rowIndex: row.rowIndex,
        phone: row.phone,
        status: ImportStatus.success,
        message: 'Imported successfully',
        studentId: userId,
        membershipId: membershipId,
        isStudentCreated: studentCreated,
      );
    } catch (e, stack) {
      log(
        'BulkImportCubit: Row ${row.rowIndex} processing error - $e',
        stackTrace: stack,
      );
      return ImportRowResult(
        rowIndex: row.rowIndex,
        phone: row.phone,
        status: ImportStatus.failed,
        message: 'Error: ${e.toString()}',
      );
    }
  }

  /// Finds existing student by phone or creates a new one.
  /// Returns (userId, wasCreated) or null on error.
  /// Tries multiple phone formats to match existing users.
  Future<(String?, bool)?> _findOrCreateStudent(ImportRowData row) async {
    // Try multiple phone formats to find existing user
    // This handles cases where phone numbers might be stored in different formats
    final phoneFormats = _getPhoneFormats(row.phone);

    for (final phoneFormat in phoneFormats) {
      final existingResult = await userRepository.getUserByPhone(phoneFormat);

      final user = existingResult.fold((failure) => null, (user) => user);

      if (user != null) {
        // Existing user found - reuse it
        log(
          'BulkImportCubit: Found existing user ${user.id} with phone format: $phoneFormat',
        );
        return (user.id, false);
      }
    }

    // No user found with any format - create new
    log('BulkImportCubit: No existing user found, creating new tenant');
    return _createStudent(row);
  }

  /// Returns list of phone number formats to try when searching for existing users.
  /// Handles different storage formats (with/without +91, with/without +, etc.)
  List<String> _getPhoneFormats(String phone) {
    final formats = <String>[];

    // Remove all non-digits first
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');

    // Format 1: As provided (with +91 if it was there)
    formats.add(phone);

    // Format 2: With +91 prefix (if 10 digits)
    if (digits.length == 10) {
      formats.add('+91$digits');
      formats.add('91$digits');
      formats.add(digits); // Just 10 digits
    }

    // Format 3: Without +91 prefix (if 12 digits starting with 91)
    if (digits.length == 12 && digits.startsWith('91')) {
      formats.add('+$digits');
      formats.add(digits); // With 91
      formats.add(digits.substring(2)); // Without 91 (10 digits)
    }

    // Format 4: Without + prefix (if 11+ digits)
    if (digits.length >= 11 && phone.startsWith('+')) {
      formats.add(digits);
    }

    // Remove duplicates and return
    return formats.toSet().toList();
  }

  /// Creates a new student user.
  Future<(String?, bool)?> _createStudent(ImportRowData row) async {
    try {
      final userId = _uuid.v4();
      final user = User(
        id: userId,
        phone: row.phone,
        name: row.studentName,
        role: UserRole.student,
        email: row.email,
        isPhoneVerified: true, // Assume verified since owner is importing
        isProfileComplete: true,
        createdAt: DateTime.now(),
      );

      final result = await userRepository.createUser(user);

      return await result.fold((failure) {
        log('BulkImportCubit: Failed to create tenant - ${failure.message}');
        return null;
      }, (createdUser) => (createdUser.id, true));
    } catch (e) {
      log('BulkImportCubit: Tenant creation error - $e');
      return null;
    }
  }

  /// Finds the bed named in an Excel row: room number first, then bed number
  /// inside that room. Returns null when either is not in the PG.
  PgBed? _findBed(ImportRowData row) {
    final room = _roomsByNumber[RoomNumberParser.normalize(row.roomNumber)];
    if (room == null) return null;
    return _bedsByRoomAndNumber['${room.id}|${_normalizeBedNumber(row.bedNumber)}'];
  }

  /// Bed numbers are stored as plain numbers ("1", "2"). Accepts "2", "02"
  /// and "Bed 2" from Excel. Anything without digits is compared as typed.
  String _normalizeBedNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isEmpty) return raw.trim().toUpperCase();
    return int.parse(digits).toString();
  }

  /// True when an active or pending stay on the bed overlaps the row's dates.
  Future<bool> _isBedBusyFor(ImportRowData row, String bedId) async {
    final result = await membershipRepository.getMembershipsByBedId(
      libraryId: _libraryId!,
      bedId: bedId,
    );
    return result.fold((failure) => false, (memberships) {
      return memberships.any(
        (m) =>
            (m.status == MembershipStatus.active ||
                m.status == MembershipStatus.pendingPayment) &&
            row.startDate.isBefore(m.endDate) &&
            row.endDate.isAfter(m.startDate),
      );
    });
  }

  /// Resets the cubit to initial state.
  void reset() {
    if (isClosed) return;
    emit(const BulkImportState());
  }

  /// Cleans up all imported data for the current library.
  /// Deletes: memberships, invoices, payments (but NOT the library or owner).
  Future<void> cleanupLibraryData() async {
    if (_libraryId == null || _ownerId == null) {
      log('BulkImportCubit: Cannot cleanup - PG or owner not set');
      return;
    }

    emit(state.copyWith(status: BulkImportStatus.importing, clearError: true));
    log('BulkImportCubit: Starting cleanup for PG $_libraryId');

    try {
      var deletedMemberships = 0;
      var deletedInvoices = 0;
      var deletedPayments = 0;

      // 1. Delete all memberships for this library
      log('BulkImportCubit: Fetching stays...');
      final membershipsResult = await membershipRepository
          .getMembershipsByLibraryId(_libraryId!);

      await membershipsResult.fold(
        (failure) async {
          log('BulkImportCubit: Failed to fetch stays - ${failure.message}');
        },
        (memberships) async {
          log('BulkImportCubit: Found ${memberships.length} stays to delete');
          for (final membership in memberships) {
            final deleteResult = await membershipRepository.deleteMembership(
              membership.id,
            );
            deleteResult.fold(
              (failure) => log(
                'BulkImportCubit: Failed to delete stay ${membership.id}',
              ),
              (_) => deletedMemberships++,
            );
          }
          log('BulkImportCubit: Deleted $deletedMemberships stays');
        },
      );

      // 2. Delete all payments for this library
      log('BulkImportCubit: Fetching payments...');
      final paymentsResult = await paymentRepository.getPaymentsByLibraryId(
        _libraryId!,
      );

      await paymentsResult.fold(
        (failure) async {
          log('BulkImportCubit: Failed to fetch payments - ${failure.message}');
        },
        (payments) async {
          log('BulkImportCubit: Found ${payments.length} payments to delete');
          for (final payment in payments) {
            final deleteResult = await paymentRepository.deletePayment(
              payment.id,
            );
            deleteResult.fold(
              (failure) => log(
                'BulkImportCubit: Failed to delete payment ${payment.id}',
              ),
              (_) => deletedPayments++,
            );
          }
          log('BulkImportCubit: Deleted $deletedPayments payments');
        },
      );

      // 3. Delete all invoices for this library
      log('BulkImportCubit: Fetching invoices for PG $_libraryId...');
      final invoicesResult = await invoiceRepository.getInvoicesForLibrary(
        _libraryId!,
      );

      await invoicesResult.fold(
        (failure) async {
          log(
            'BulkImportCubit: ❌ Failed to fetch invoices - ${failure.message}',
          );
          log('BulkImportCubit: Error type: ${failure.runtimeType}');
        },
        (invoices) async {
          log('BulkImportCubit: ✅ Found ${invoices.length} invoices to delete');
          if (invoices.isEmpty) {
            log('BulkImportCubit: No invoices found for PG $_libraryId');
          } else {
            for (final invoice in invoices) {
              log(
                'BulkImportCubit: Deleting invoice ${invoice.id} (${invoice.invoiceNumber})...',
              );
              final deleteResult = await invoiceRepository.deleteInvoice(
                invoice.id,
              );
              deleteResult.fold(
                (failure) {
                  log(
                    'BulkImportCubit: ❌ Failed to delete invoice ${invoice.id}: ${failure.message}',
                  );
                },
                (_) {
                  deletedInvoices++;
                  log('BulkImportCubit: ✅ Deleted invoice ${invoice.id}');
                },
              );
            }
            log(
              'BulkImportCubit: ✅ Successfully deleted $deletedInvoices out of ${invoices.length} invoices',
            );
          }
        },
      );

      log('BulkImportCubit: ✅ Cleanup complete!');
      log('  📊 Summary:');
      log('    - Stays deleted: $deletedMemberships');
      log('    - Payments deleted: $deletedPayments');
      log('    - Invoices deleted: $deletedInvoices');

      emit(
        state.copyWith(
          status: BulkImportStatus.complete,
          importSummary: ImportSummary(
            totalRows: deletedMemberships + deletedPayments + deletedInvoices,
            successCount:
                deletedMemberships + deletedPayments + deletedInvoices,
            skippedCount: 0,
            failedCount: 0,
            studentsCreated: 0,
            studentsReused: 0,
            results: [],
          ),
        ),
      );
    } catch (e) {
      log('BulkImportCubit: Cleanup error - $e');
      emit(
        state.copyWith(
          status: BulkImportStatus.error,
          errorMessage: 'Cleanup failed: $e',
        ),
      );
    }
  }
}
