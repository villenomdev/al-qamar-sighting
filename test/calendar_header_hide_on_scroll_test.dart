// Tests for Allyson's 2026-12-11 requests on the calendar screen:
//  - the calendar has the same calligraphy header as the home screen
//    (SliverAppBar without pinned/floating), and it hides when the
//    user scrolls down, only reappearing when the user scrolls back
//    up and reaches the top;
//  - the month fits on screen at rest, so the scroll extent that
//    lets the header disappear comes from extra space at the bottom
//    of the scroll view — without it there was no scrolling at all,
//    which is what his video showed (dragging did nothing and the
//    header "came back" every time).
import 'package:al_qamar_sighting/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const AlQamarApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('calendar header hides on scroll down and reappears at the top',
      (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Calendário'));
    await tester.pumpAndSettle();

    // A tela do calendário tem o mesmo cabeçalho de caligrafia da
    // tela inicial, visível no topo, com a grade do mês abaixo.
    final header = find.byKey(const Key('calligraphyHeader'));
    expect(header, findsOneWidget,
        reason: 'the calendar must show the calligraphy header at rest');
    expect(tester.getRect(header).top, greaterThanOrEqualTo(0.0));
    expect(find.textContaining('2026'), findsWidgets);

    // Drag down: the header scrolls away with the content. A
    // SliverAppBar that is fully off-screen is unmounted, so the
    // header is not just invisible — it is gone from the tree.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(header, findsNothing,
        reason: 'the header must be gone after scrolling down');

    // Drag back up, all the way to the top: the header comes back.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(header, findsOneWidget,
        reason: 'the header must be back once the user reaches the top');
    expect(tester.getRect(header).top, greaterThanOrEqualTo(0.0));

    expect(tester.takeException(), isNull);
  });
}
