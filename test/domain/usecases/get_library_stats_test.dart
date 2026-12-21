import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:pg_manager/data/failures/data_failures.dart';
import 'package:pg_manager/domain/entities/membership.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/repositories/membership_repository.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';
import 'package:pg_manager/domain/usecases/get_library_stats.dart';

import 'get_library_stats_test.mocks.dart';

@GenerateMocks([MembershipRepository, RoomRepository])
void main() {
  late GetLibraryStats useCase;
  late MockMembershipRepository mockMembershipRepo;
  late MockRoomRepository mockRoomRepo;

  setUp(() {
    mockMembershipRepo = MockMembershipRepository();
    mockRoomRepo = MockRoomRepository();
    useCase = GetLibraryStats(
      membershipRepository: mockMembershipRepo,
      roomRepository: mockRoomRepo,
    );
  });

  final now = DateTime.now();

  PgBed bed(String id, {bool isActive = true}) => PgBed(
    id: id,
    pgPropertyId: 'lib-1',
    roomId: 'room-1',
    bedNumber: '1',
    monthlyRent: 5000,
    isActive: isActive,
  );

  Membership stay(
    String id, {
    required String? bedId,
    MembershipStatus status = MembershipStatus.active,
    DateTime? startDate,
    DateTime? endDate,
  }) => Membership(
    id: id,
    userId: 'user-$id',
    libraryId: 'lib-1',
    plan: MembershipPlan.monthly,
    startDate: startDate ?? now.subtract(const Duration(days: 10)),
    endDate: endDate ?? now.add(const Duration(days: 20)),
    status: status,
    phoneNumber: '+919876543210',
    roomId: bedId == null ? null : 'room-1',
    bedId: bedId,
    bedLabel: bedId == null ? null : 'Room 101 · Bed 1',
    monthlyRent: 5000,
  );

  void stubBeds(List<PgBed> beds) {
    when(
      mockRoomRepo.getBedsByLibrary(any),
    ).thenAnswer((_) async => Right(beds));
  }

  void stubMemberships(List<Membership> memberships) {
    when(
      mockMembershipRepo.getActiveAndReservedMembershipsForLibrary(any),
    ).thenAnswer((_) async => Right(memberships));
  }

  group('GetLibraryStats', () {
    test('returns empty stats when library ID is empty', () async {
      final result = await useCase(const GetLibraryStatsParams(libraryId: ''));

      result.fold((l) => fail('Should not return failure'), (r) {
        expect(r.totalSeats, 0);
        expect(r.occupiedSeats, 0);
        expect(r.reservedSeats, 0);
      });
    });

    test(
      'total is the number of active beds, inactive beds are excluded',
      () async {
        stubBeds([bed('b1'), bed('b2'), bed('b3', isActive: false)]);
        stubMemberships([]);

        final result = await useCase(
          const GetLibraryStatsParams(libraryId: 'lib-1'),
        );

        result.fold((l) => fail('Should not return failure'), (r) {
          expect(r.totalSeats, 2);
          expect(r.occupiedSeats, 0);
          expect(r.reservedSeats, 0);
        });
      },
    );

    test('returns zero total when the library has no beds', () async {
      stubBeds([]);
      stubMemberships([]);

      final result = await useCase(
        const GetLibraryStatsParams(libraryId: 'lib-1'),
      );

      result.fold((l) => fail('Should not return failure'), (r) {
        expect(r.totalSeats, 0);
        expect(r.occupiedSeats, 0);
      });
    });

    test('counts occupied and reserved beds by bedId', () async {
      stubBeds([bed('b1'), bed('b2'), bed('b3'), bed('b4')]);
      stubMemberships([
        stay('m1', bedId: 'b1'),
        stay('m2', bedId: 'b2'),
        stay('m3', bedId: 'b3', status: MembershipStatus.pendingPayment),
      ]);

      final result = await useCase(
        const GetLibraryStatsParams(libraryId: 'lib-1'),
      );

      result.fold((l) => fail('Should not return failure'), (r) {
        expect(r.totalSeats, 4);
        expect(r.occupiedSeats, 2);
        expect(r.reservedSeats, 1);
      });
    });

    test('several stays on the same bed count as one bed', () async {
      stubBeds([bed('b1')]);
      stubMemberships([
        stay('m1', bedId: 'b1'),
        stay(
          'm2',
          bedId: 'b1',
          status: MembershipStatus.pendingPayment,
          startDate: now.add(const Duration(days: 30)),
          endDate: now.add(const Duration(days: 60)),
        ),
      ]);

      final result = await useCase(
        const GetLibraryStatsParams(libraryId: 'lib-1'),
      );

      result.fold((l) => fail('Should not return failure'), (r) {
        expect(r.totalSeats, 1);
        expect(r.occupiedSeats, 1);
        expect(r.reservedSeats, 0, reason: 'the bed is already occupied');
      });
    });

    test('ignores memberships without a bedId', () async {
      stubBeds([bed('b1')]);
      stubMemberships([stay('m1', bedId: null)]);

      final result = await useCase(
        const GetLibraryStatsParams(libraryId: 'lib-1'),
      );

      result.fold((l) => fail('Should not return failure'), (r) {
        expect(r.occupiedSeats, 0);
        expect(r.reservedSeats, 0);
      });
    });

    test('future-dated active stay is not counted as occupied', () async {
      stubBeds([bed('b1')]);
      stubMemberships([
        stay(
          'm1',
          bedId: 'b1',
          startDate: now.add(const Duration(days: 5)),
          endDate: now.add(const Duration(days: 35)),
        ),
      ]);

      final result = await useCase(
        const GetLibraryStatsParams(libraryId: 'lib-1'),
      );

      result.fold((l) => fail('Should not return failure'), (r) {
        expect(r.occupiedSeats, 0);
      });
    });

    test('propagates bed loading failure', () async {
      when(
        mockRoomRepo.getBedsByLibrary(any),
      ).thenAnswer((_) async => const Left(ServerFailure(message: 'boom')));

      final result = await useCase(
        const GetLibraryStatsParams(libraryId: 'lib-1'),
      );

      expect(result.isLeft(), true);
    });
  });
}
