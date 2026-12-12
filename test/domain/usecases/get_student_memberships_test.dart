import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:pg_manager/domain/entities/library.dart';
import 'package:pg_manager/domain/entities/membership.dart';
import 'package:pg_manager/domain/failures/membership_failures.dart';
import 'package:pg_manager/domain/repositories/library_repository.dart';
import 'package:pg_manager/domain/repositories/membership_repository.dart';
import 'package:pg_manager/domain/usecases/get_student_memberships.dart';

import 'get_student_memberships_test.mocks.dart';

@GenerateMocks([MembershipRepository, LibraryRepository])
void main() {
  late GetStudentMemberships useCase;
  late MockMembershipRepository mockMembershipRepo;
  late MockLibraryRepository mockLibraryRepo;

  setUp(() {
    mockMembershipRepo = MockMembershipRepository();
    mockLibraryRepo = MockLibraryRepository();
    useCase = GetStudentMemberships(
      membershipRepository: mockMembershipRepo,
      libraryRepository: mockLibraryRepo,
    );
  });

  const testUserId = 'user-123';
  const testLibraryId = 'lib-123';

  final testLibrary = Library(
    id: testLibraryId,
    ownerId: 'owner-1',
    name: 'Central PG',
    location: 'Mumbai',
    capacity: 10,
  );

  final now = DateTime.now();

  Membership stay(
    String id, {
    String? bedId = 'bed-1',
    MembershipStatus status = MembershipStatus.active,
    DateTime? startDate,
    DateTime? endDate,
    double rent = 5000,
  }) => Membership(
    id: id,
    userId: testUserId,
    libraryId: testLibraryId,
    plan: MembershipPlan.monthly,
    startDate: startDate ?? now.subtract(const Duration(days: 5)),
    endDate: endDate ?? now.add(const Duration(days: 25)),
    status: status,
    phoneNumber: '+919876543210',
    roomId: bedId == null ? null : 'room-1',
    bedId: bedId,
    bedLabel: bedId == null ? null : 'Room 101 · Bed 2',
    monthlyRent: rent,
  );

  void stubMemberships(List<Membership> memberships) {
    when(
      mockMembershipRepo.getMembershipsByUserId(testUserId),
    ).thenAnswer((_) async => Right(memberships));
  }

  void stubLibrary([Library? library]) {
    when(
      mockLibraryRepo.getLibraryById(testLibraryId),
    ).thenAnswer((_) async => Right(library ?? testLibrary));
  }

  Future<List<StudentMembershipInfo>> run() async {
    final result = await useCase(
      const GetStudentMembershipsParams(userId: testUserId),
    );
    return result.getOrElse(() => fail('Should not return failure'));
  }

  group('GetStudentMemberships', () {
    test('returns an empty list when the student has no stays', () async {
      stubMemberships([]);

      expect(await run(), isEmpty);
    });

    test('shows an active stay as current with the library name', () async {
      stubMemberships([stay('m1')]);
      stubLibrary();

      final infos = await run();

      expect(infos, hasLength(1));
      expect(infos.first.isActive, true);
      expect(infos.first.isPendingPayment, false);
      expect(infos.first.libraryName, 'Central PG');
    });

    test('marks a pending-payment stay as pending', () async {
      stubMemberships([stay('m1', status: MembershipStatus.pendingPayment)]);
      stubLibrary();

      final infos = await run();

      expect(infos.first.isPendingPayment, true);
      expect(infos.first.isActive, false);
    });

    test('exposes the bed label and monthly rent of the stay', () async {
      stubMemberships([stay('m1', rent: 6500)]);
      stubLibrary();

      final info = (await run()).first;

      expect(info.bedLabel, 'Room 101 · Bed 2');
      expect(info.monthlyRent, 6500);
    });

    test('payment amount is bed rent for the stay length', () async {
      stubMemberships([stay('m1', rent: 6000)]);
      stubLibrary();

      final info = (await run()).first;
      final expected = 6000 * info.membership.effectiveDurationInDays / 30.0;

      expect(info.paymentAmount, closeTo(expected, 0.01));
    });

    test('one card per bed when the student holds two beds', () async {
      stubMemberships([stay('m1', bedId: 'bed-1'), stay('m2', bedId: 'bed-2')]);
      stubLibrary();

      final infos = await run();

      expect(infos, hasLength(2));
      expect(infos.map((i) => i.membership.bedId).toSet(), {'bed-1', 'bed-2'});
    });

    test(
      'a later stay on the same bed shows as upcoming on the card',
      () async {
        stubMemberships([
          stay('m1', bedId: 'bed-1'),
          stay(
            'm2',
            bedId: 'bed-1',
            status: MembershipStatus.pendingPayment,
            startDate: now.add(const Duration(days: 30)),
            endDate: now.add(const Duration(days: 60)),
          ),
        ]);
        stubLibrary();

        final infos = await run();

        expect(infos, hasLength(1));
        expect(infos.first.membership.id, 'm1');
        expect(infos.first.upcomingMembership?.id, 'm2');
      },
    );

    test('an expired stay with nothing newer is still listed', () async {
      stubMemberships([
        stay(
          'm1',
          status: MembershipStatus.expired,
          startDate: now.subtract(const Duration(days: 60)),
          endDate: now.subtract(const Duration(days: 30)),
        ),
      ]);
      stubLibrary();

      final infos = await run();

      expect(infos, hasLength(1));
      expect(infos.first.isExpired, true);
      expect(infos.first.isActive, false);
    });

    test('cancelled stays are not listed', () async {
      stubMemberships([stay('m1', status: MembershipStatus.cancelled)]);
      stubLibrary();

      expect(await run(), isEmpty);
    });

    test('propagates a repository failure', () async {
      when(
        mockMembershipRepo.getMembershipsByUserId(testUserId),
      ).thenAnswer((_) async => const Left(MembershipNotFoundFailure()));

      final result = await useCase(
        const GetStudentMembershipsParams(userId: testUserId),
      );

      expect(result.isLeft(), true);
    });

    test('still returns the stay when the library cannot be loaded', () async {
      stubMemberships([stay('m1')]);
      when(
        mockLibraryRepo.getLibraryById(testLibraryId),
      ).thenAnswer((_) async => const Right(null));

      final infos = await run();

      expect(infos, hasLength(1));
      expect(infos.first.libraryName, isNull);
    });
  });
}
