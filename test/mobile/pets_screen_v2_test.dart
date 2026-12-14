import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vetcare_mobile/app.dart';
import 'package:vetcare_mobile/core/l10n/uk_strings.dart';
import 'package:vetcare_mobile/data/repositories/pet_repository.dart';

Future<void> _pumpNewUi(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    VetCareApp(
        repository: DemoPetRepository(ukrainian: true),
        isDemo: true,
        newUi: true),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'new UI shows Ukrainian H1 and accent primary action (ENABLE_NEW_UI)',
      (tester) async {
    await _pumpNewUi(tester);
    expect(find.text(UkStrings.petsTitle), findsOneWidget);
    expect(find.text(UkStrings.addPet), findsOneWidget);
    expect(find.text('Кіт · Метис'), findsOneWidget);
    final title = tester.widget<Text>(find.text(UkStrings.petsTitle));
    final body = tester.widget<Text>(find.text(UkStrings.petsSubtitle));
    expect(title.style!.fontSize! / body.style!.fontSize!,
        greaterThanOrEqualTo(2));
  });

  testWidgets('add-pet sheet validates, saves with accent button and cancels',
      (tester) async {
    await _pumpNewUi(tester);
    await tester.tap(find.text(UkStrings.addPet));
    await tester.pumpAndSettle();
    await tester.tap(find.text(UkStrings.save));
    await tester.pumpAndSettle();
    expect(find.text(UkStrings.nameRequired), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, UkStrings.name), 'Рекс');
    await tester.enterText(
        find.widgetWithText(TextFormField, UkStrings.species), 'Собака');
    await tester.tap(find.text(UkStrings.save));
    await tester.pumpAndSettle();
    expect(find.text('Рекс'), findsOneWidget);
    expect(find.text(UkStrings.petSaved), findsOneWidget);
    await tester.tap(find.text(UkStrings.addPet));
    await tester.pumpAndSettle();
    await tester.tap(find.text(UkStrings.cancel));
    await tester.pumpAndSettle();
    expect(find.text(UkStrings.save), findsNothing);
  });

  testWidgets('pet details give feedback for the booking action',
      (tester) async {
    await _pumpNewUi(tester);
    await tester.tap(find.text('Барсик'));
    await tester.pumpAndSettle();
    expect(find.text(UkStrings.medicalCard), findsOneWidget);
    await tester.tap(find.text(UkStrings.book));
    await tester.pump();
    expect(find.text(UkStrings.bookSoon), findsOneWidget);
  });

  testWidgets('save button is locked while saving and ignores a second tap',
      (tester) async {
    await _pumpNewUi(tester);
    await tester.tap(find.text(UkStrings.addPet));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, UkStrings.name), 'Рекс');
    await tester.enterText(
        find.widgetWithText(TextFormField, UkStrings.species), 'Собака');
    await tester.tap(find.text(UkStrings.save));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(UkStrings.saving), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = tester.widget<FilledButton>(find.ancestor(
        of: find.text(UkStrings.saving), matching: find.byType(FilledButton)));
    expect(button.onPressed, isNull);
    await tester.tap(find.text(UkStrings.saving), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Рекс'), findsOneWidget);
    expect(find.text(UkStrings.petSaved), findsOneWidget);
  });
}
