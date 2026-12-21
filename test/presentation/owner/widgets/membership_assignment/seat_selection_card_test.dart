import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/domain/entities/membership.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/presentation/owner/cubit/membership_assignment_state.dart';
import 'package:pg_manager/presentation/owner/widgets/membership_assignment/membership_seat_selection.dart';

const doubleRoom = PgRoom(
  id: 'r201',
  pgPropertyId: 'lib',
  roomNumber: '201',
  bedCount: 2,
  roomType: PgRoomType.double,
);

const tripleRoom = PgRoom(
  id: 'r301',
  pgPropertyId: 'lib',
  roomNumber: '301',
  bedCount: 3,
  roomType: PgRoomType.triple,
);

const bed1 = PgBed(
  id: 'b1',
  pgPropertyId: 'lib',
  roomId: 'r201',
  bedNumber: '1',
  monthlyRent: 5000,
);

const bed2 = PgBed(
  id: 'b2',
  pgPropertyId: 'lib',
  roomId: 'r201',
  bedNumber: '2',
  monthlyRent: 5000,
);

const t1 = PgBed(
  id: 't1',
  pgPropertyId: 'lib',
  roomId: 'r301',
  bedNumber: '1',
  monthlyRent: 3500,
);

const t2 = PgBed(
  id: 't2',
  pgPropertyId: 'lib',
  roomId: 'r301',
  bedNumber: '2',
  monthlyRent: 3500,
);

const t3 = PgBed(
  id: 't3',
  pgPropertyId: 'lib',
  roomId: 'r301',
  bedNumber: '3',
  monthlyRent: 3500,
);

Membership stay(
  String bedId,
  String name, {
  MembershipStatus status = MembershipStatus.active,
}) => Membership(
  id: 'm$bedId',
  libraryId: 'lib',
  plan: MembershipPlan.monthly,
  startDate: DateTime(2026, 1, 1),
  endDate: DateTime(2099, 1, 1),
  status: status,
  phoneNumber: '9999999999',
  bedId: bedId,
  studentName: name,
);

void main() {
  Widget host(
    MembershipAssignmentState state, {
    void Function(String bedId, String roomId)? onBed,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: BedSelectionCard(
            state: state,
            onSetUpRooms: () {},
            isCollapsed: false,
            enabled: true,
            onBedSelected: onBed ?? (_, _) {},
            onChangeSelection: () {},
          ),
        ),
      ),
    );
  }

  MembershipAssignmentState withRooms({
    List<Membership> memberships = const [],
    bool both = true,
  }) {
    return MembershipAssignmentState(
      rooms: both ? const [doubleRoom, tripleRoom] : const [doubleRoom],
      beds: both ? const [bed1, bed2, t1, t2, t3] : const [bed1, bed2],
      memberships: memberships,
    );
  }

  testWidgets('long pressing a taken bed lists its tenant details', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        withRooms(
          both: false,
          memberships: [
            stay('b1', 'Asha'),
            stay('b2', 'Ravi', status: MembershipStatus.pendingPayment),
          ],
        ),
      ),
    );

    await tester.longPress(find.text('Asha'));
    await tester.pumpAndSettle();

    expect(find.text('Room 201 · Bed 1'), findsOneWidget);
    expect(find.text('Asha'), findsWidgets);
    expect(find.text('Reserved'), findsOneWidget);
    expect(find.text('9999999999'), findsWidgets);
  });

  testWidgets('long pressing a free bed does nothing', (tester) async {
    await tester.pumpWidget(host(withRooms(both: false)));

    await tester.longPress(find.text('Bed 1').first);
    await tester.pumpAndSettle();

    expect(find.text('Currently vacant'), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('every room and its beds show without choosing a room', (
    tester,
  ) async {
    await tester.pumpWidget(host(withRooms()));

    expect(find.text('Room 201 · Double Sharing'), findsOneWidget);
    expect(find.text('Room 301 · Triple Sharing'), findsOneWidget);
    expect(find.text('Bed 2'), findsNWidgets(2));
    expect(find.text('Bed 3'), findsOneWidget);
    expect(find.text('5 free of 5 beds'), findsOneWidget);
    expect(find.textContaining('₹5000/month'), findsOneWidget);
    expect(find.textContaining('₹3500/month'), findsOneWidget);
  });

  testWidgets('a taken bed shows who holds it, and a reserved one says so', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        withRooms(
          both: false,
          memberships: [
            stay('b1', 'Asha'),
            stay('b2', 'Ravi', status: MembershipStatus.pendingPayment),
          ],
        ),
      ),
    );

    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Ravi'), findsOneWidget);
    expect(find.text('0 free of 2 beds'), findsOneWidget);
  });

  testWidgets('tapping a free bed picks the bed and its room together', (
    tester,
  ) async {
    String? pickedBed;
    String? pickedRoom;
    await tester.pumpWidget(
      host(
        withRooms(),
        onBed: (bedId, roomId) {
          pickedBed = bedId;
          pickedRoom = roomId;
        },
      ),
    );

    await tester.tap(find.text('Bed 3'));
    await tester.pump();
    expect(pickedBed, 't3');
    expect(pickedRoom, 'r301');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a taken bed stays selectable for advance booking', (
    tester,
  ) async {
    String? pickedBed;
    await tester.pumpWidget(
      host(
        withRooms(both: false, memberships: [stay('b1', 'Asha')]),
        onBed: (bedId, _) => pickedBed = bedId,
      ),
    );

    await tester.tap(find.text('Bed 1'));
    await tester.pump();
    expect(pickedBed, 'b1', reason: 'advance booking must stay possible');
  });

  testWidgets('the room filter narrows the beds to one room', (tester) async {
    await tester.pumpWidget(host(withRooms()));

    await tester.tap(find.text('Room 301 · 3 free'));
    await tester.pump();

    expect(find.text('Bed 3'), findsOneWidget);
    expect(find.text('Room 201 · Double Sharing'), findsNothing);
  });
}
