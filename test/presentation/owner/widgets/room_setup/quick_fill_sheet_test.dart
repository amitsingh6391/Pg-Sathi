import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/presentation/owner/widgets/room_setup/quick_fill_sheet.dart';

void main() {
  testWidgets('floors mode generates rooms and returns them', (tester) async {
    List<String>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await showQuickFillSheet(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Default: 2 floors x 10 rooms.
    expect(find.text('20 rooms: 101 to 210'), findsOneWidget);
    await tester.tap(find.text('Add 20 rooms'));
    await tester.pumpAndSettle();

    expect(result, hasLength(20));
    expect(result!.first, '101');
    expect(result!.last, '210');
  });

  testWidgets('a count above the limit cannot be added', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showQuickFillSheet(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('In a row'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'How many rooms'),
      '500',
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('up to 100 rooms'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Add rooms'),
    );
    expect(button.onPressed, isNull);
  });
}
