import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:pg_manager/domain/entities/membership.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/failures/bed_failures.dart';
import 'package:pg_manager/domain/failures/membership_failures.dart';
import 'package:pg_manager/domain/repositories/invoice_repository.dart';
import 'package:pg_manager/domain/repositories/membership_repository.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';
import 'package:pg_manager/domain/usecases/update_membership.dart';

import 'update_membership_test.mocks.dart';

@GenerateMocks([MembershipRepository, InvoiceRepository, RoomRepository])
void main() {
  late UpdateMembership useCase;
  late MockMembershipRepository mockRepository;
  late MockInvoiceRepository mockInvoiceRepository;
  late MockRoomRepository mockRoomRepository;

  setUp(() {
    mockRepository = MockMembershipRepository();
    mockInvoiceRepository = MockInvoiceRepository();
    mockRoomRepository = MockRoomRepository();
    useCase = UpdateMembership(
      membershipRepository: mockRepository,
      invoiceRepository: mockInvoiceRepository,
      roomRepository: mockRoomRepository,
    );
  });

  final now = DateTime.now();

  final testMembership = Membership(
    id: 'mem-1',
    userId: 'user-1',
    libraryId: 'lib-1',
    plan: MembershipPlan.monthly,
    startDate: now.subtract(const Duration(days: 10)),
    endDate: now.add(const Duration(days: 20)),
    status: MembershipStatus.active,
    phoneNumber: '+919876543210',
    roomId: 'room-1',
    bedId: 'bed-1',
    bedLabel: '101 · Bed 1',
    monthlyRent: 5000,
  );

  const room101 = PgRoom(
    id: 'room-1',
    pgPropertyId: 'lib-1',
    roomNumber: '101',
    bedCount: 2,
  );
  const room202 = PgRoom(
    id: 'room-2',
    pgPropertyId: 'lib-1',
    roomNumber: '202',
    bedCount: 3,
  );

  const bed1 = PgBed(
    id: 'bed-1',
    pgPropertyId: 'lib-1',
    roomId: 'room-1',
    bedNumber: '1',
    monthlyRent: 5000,
  );
  const bed2 = PgBed(
    id: 'bed-2',
    pgPropertyId: 'lib-1',
    roomId: 'room-1',
    bedNumber: '2',
    monthlyRent: 5500,
  );
  const bed3 = PgBed(
    id: 'bed-3',
    pgPropertyId: 'lib-1',
    roomId: 'room-2',
    bedNumber: '3',
    monthlyRent: 7000,
  );

  void stubRooms() {
    when(
      mockRoomRepository.getBedsByLibrary(any),
    ).thenAnswer((_) async => const Right([bed1, bed2, bed3]));
    when(
      mockRoomRepository.getRoomsByLibrary(any),
    ).thenAnswer((_) async => const Right([room101, room202]));
  }

  void stubOccupants(List<Membership> occupants) {
    when(
      mockRepository.getMembershipsByBedId(
        libraryId: anyNamed('libraryId'),
        bedId: anyNamed('bedId'),
      ),
    ).thenAnswer((_) async => Right(occupants));
  }

  void stubExisting(Membership membership) {
    when(
      mockRepository.getMembershipById(any),
    ).thenAnswer((_) async => Right(membership));
  }

  void stubUpdateEcho() {
    when(mockRepository.updateMembership(any)).thenAnswer(
      (inv) async => Right(inv.positionalArguments[0] as Membership),
    );
  }

  group('UpdateMembership', () {
    test(
      'returns InvalidMembershipDataFailure when membership ID is empty',
      () async {
        final result = await useCase(
          const UpdateMembershipParams(membershipId: '', newBedId: 'bed-2'),
        );

        expect(result.isLeft(), true);
        result.fold(
          (l) => expect(l, isA<InvalidMembershipDataFailure>()),
          (r) => fail('Should not return success'),
        );
      },
    );

    test('rejects an expired stay', () async {
      stubExisting(testMembership.copyWith(status: MembershipStatus.expired));

      final result = await useCase(
        const UpdateMembershipParams(membershipId: 'mem-1', newBedId: 'bed-2'),
      );

      result.fold((l) {
        expect(l, isA<MembershipNotActiveFailure>());
        expect(l.message, contains('expired'));
      }, (r) => fail('Should not return success'));
    });

    test('rejects a cancelled stay', () async {
      stubExisting(testMembership.copyWith(status: MembershipStatus.cancelled));

      final result = await useCase(
        const UpdateMembershipParams(membershipId: 'mem-1', newBedId: 'bed-2'),
      );

      result.fold(
        (l) => expect(l, isA<MembershipNotActiveFailure>()),
        (r) => fail('Should not return success'),
      );
    });

    test('moving to a free bed takes that bed room, label and rent', () async {
      stubExisting(testMembership);
      stubRooms();
      stubOccupants([]);
      stubUpdateEcho();

      final result = await useCase(
        const UpdateMembershipParams(membershipId: 'mem-1', newBedId: 'bed-3'),
      );

      expect(result.isRight(), true);
      result.fold((l) => fail('Should not return failure: ${l.message}'), (r) {
        expect(r.bedId, 'bed-3');
        expect(r.roomId, 'room-2');
        expect(r.bedLabel, '202 · Bed 3');
        expect(r.monthlyRent, 7000);
        // Editing a bed must not change the stay status.
        expect(r.status, MembershipStatus.active);
      });
    });

    test('keeps pending-payment status when only the bed changes', () async {
      stubExisting(
        testMembership.copyWith(status: MembershipStatus.pendingPayment),
      );
      stubRooms();
      stubOccupants([]);
      stubUpdateEcho();

      final result = await useCase(
        const UpdateMembershipParams(membershipId: 'mem-1', newBedId: 'bed-2'),
      );

      result.fold((l) => fail('Should not return failure: ${l.message}'), (r) {
        expect(r.bedId, 'bed-2');
        expect(r.bedLabel, '101 · Bed 2');
        expect(r.monthlyRent, 5500);
        expect(r.status, MembershipStatus.pendingPayment);
      });
    });

    test('rejects a bed already held by another stay', () async {
      stubExisting(testMembership);
      stubRooms();
      stubOccupants([
        testMembership.copyWith(
          id: 'mem-9',
          bedId: 'bed-2',
          status: MembershipStatus.active,
        ),
      ]);

      final result = await useCase(
        const UpdateMembershipParams(membershipId: 'mem-1', newBedId: 'bed-2'),
      );

      expect(result.isLeft(), true);
      result.fold(
        (l) => expect(l, isA<BedAlreadyOccupiedFailure>()),
        (r) => fail('Should not return success'),
      );
      verifyNever(mockRepository.updateMembership(any));
    });

    test('rejects a bed that does not exist', () async {
      stubExisting(testMembership);
      stubRooms();

      final result = await useCase(
        const UpdateMembershipParams(
          membershipId: 'mem-1',
          newBedId: 'missing',
        ),
      );

      result.fold(
        (l) => expect(l, isA<BedNotFoundFailure>()),
        (r) => fail('Should not return success'),
      );
    });

    test('rejects an end date before the start date', () async {
      stubExisting(testMembership);

      final result = await useCase(
        UpdateMembershipParams(
          membershipId: 'mem-1',
          newExpiryDate: now.subtract(const Duration(days: 30)),
        ),
      );

      result.fold(
        (l) => expect(l, isA<InvalidExpiryDateFailure>()),
        (r) => fail('Should not return success'),
      );
    });

    test('changing only the student name keeps the bed', () async {
      stubExisting(testMembership);
      stubUpdateEcho();

      final result = await useCase(
        const UpdateMembershipParams(
          membershipId: 'mem-1',
          newStudentName: 'Asha Rao',
        ),
      );

      result.fold((l) => fail('Should not return failure'), (r) {
        expect(r.studentName, 'Asha Rao');
        expect(r.bedId, 'bed-1');
        expect(r.bedLabel, '101 · Bed 1');
      });
      verifyNever(mockRoomRepository.getBedsByLibrary(any));
    });
  });
}
