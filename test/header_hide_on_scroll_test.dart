// Tests for Allyson's 2026-12-10 requests:
//  - the calligraphy header hides when the user scrolls down and
//    reappears when the user scrolls back up and reaches the top
//    (SliverAppBar without pinned/floating);
//  - only the active bottom tab (Início) is gold: the FAQ tab icon
//    (rub el hizb) is the same muted color as the other inactive tabs;
//  - the five bottom tabs are close together (Allyson, 2026-12-11):
//    the gap between one tab and the next is only about the width of
//    four vertical bars ("||||"), ~10 px, so they fit a 390 px screen.
import 'package:al_qamar_sighting/main.dart';
import 'package:al_qamar_sighting/widgets/rub_el_hizb.dart';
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
  testWidgets('header hides on scroll down and reappears at the top',
      (tester) async {
    await _pumpApp(tester);

    final header = find.byKey(const Key('calligraphyHeader'));
    expect(header, findsOneWidget,
        reason: 'the calligraphy header must be visible at the top');
    expect(tester.getRect(header).top, greaterThanOrEqualTo(0.0));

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

  testWidgets(
      'only the active tab is gold; the FAQ icon is muted like the '
      'other inactive tabs, and the tabs are only about four bars '
      'apart on a 390 px screen', (tester) async {
    await _pumpApp(tester);

    // The FAQ tab (rub el hizb) is never the selected tab — it opens
    // the popup instead of switching screens — so it must use the
    // same muted color as the other inactive tabs, not gold.
    final faqIcon = tester.widget<RubElHizbIcon>(find.byType(RubElHizbIcon));
    expect(faqIcon.color, const Color(0xFF9DB1D6),
        reason: 'the inactive FAQ icon must be muted, not gold');

    // The active tab (Início) is gold; the inactive ones are muted.
    // (The colors still come from the theme.)
    final theme = Theme.of(tester.element(find.byKey(const Key('bottomNav'))));
    expect(theme.bottomNavigationBarTheme.selectedItemColor,
        const Color(0xFFECD27C),
        reason: 'only the active tab must be gold');
    expect(theme.bottomNavigationBarTheme.unselectedItemColor,
        const Color(0xFF9DB1D6));
    // And the active tab really renders in gold: label and icon.
    expect(tester.widget<Text>(find.text('Início')).style?.color,
        const Color(0xFFECD27C));
    expect(
        IconTheme.of(tester.element(find.byIcon(Icons.nightlight_round_outlined))).color,
        const Color(0xFFECD27C));

    // Tabs much closer together (Allyson, 2026-12-11): the gap
    // between one tab and the next is only about the width of four
    // vertical bars ("||||"), ~10 px — not the whole screen width
    // spread of the standard BottomNavigationBar. Icons are 28 px
    // and labels 14 px (Allyson, 2026-12-11: bigger icons and font),
    // still close together and fitting a 390 px screen.
    expect(tester.widget<Text>(find.text('Início')).style?.fontSize, 13.0,
        reason: 'the nav labels must be 13 px, como na web');
    expect(
        IconTheme.of(tester.element(find.byIcon(Icons.nightlight_round_outlined))).size,
        28.0,
        reason: 'the nav icons must be 28 px');
    expect(tester.widget<RubElHizbIcon>(find.byType(RubElHizbIcon)).size, 30.0,
        reason: 'the FAQ rub el hizb icon must be 30 px, como na web');
    const labels = ['Início', 'Calendário', 'Mapa', 'FAQ', 'Configurações'];
    for (var i = 0; i < labels.length - 1; i++) {
      final left = tester.getRect(find.text(labels[i]));
      final right = tester.getRect(find.text(labels[i + 1]));
      final gap = right.left - left.right;
      expect(gap, greaterThanOrEqualTo(4.0),
          reason: 'tabs must not touch: ${labels[i]} / ${labels[i + 1]}');
      expect(gap, lessThanOrEqualTo(24.0),
          reason: 'tabs must be only ~four bars apart: '
              '${labels[i]} / ${labels[i + 1]} (gap $gap)');
    }
    expect(find.text('Configurações'), findsOneWidget,
        reason: 'the longest label must still fit on the screen');
    expect(tester.takeException(), isNull);
  });
}
