import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/widgets/search/search_suggestion_bar.dart';

void main() {
  testWidgets('hint uses a continuous opaque vertical transition', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: SearchSuggestionBar())),
      ),
    );

    expect(find.text('Search "Doctor"'), findsOneWidget);
    final restingY = tester.getTopLeft(find.text('Search "Doctor"')).dy;

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));

    final outgoingY = tester.getTopLeft(find.text('Search "Doctor"')).dy;
    final incomingY = tester.getTopLeft(find.text('Search "Napa"')).dy;
    final lineHeight = tester.getSize(find.text('Search "Doctor"')).height;

    expect(outgoingY, lessThan(restingY));
    expect(incomingY, greaterThan(restingY));
    expect(incomingY - outgoingY, closeTo(lineHeight, 1));
    expect(
      find.descendant(
        of: find.byType(AnimatedSwitcher),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Search "Napa"'), findsOneWidget);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Search "Napa"'), findsOneWidget);
  });

  testWidgets('typing hides the hint and clearing resumes from the same item', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: SearchSuggestionBar())),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Napa');
    await tester.pump();
    expect(find.textContaining('Search "'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('Search "Doctor"'), findsOneWidget);
  });

  testWidgets('disposing the search bar cancels its hint timer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: SearchSuggestionBar())),
      ),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));

    expect(tester.takeException(), isNull);
  });
}
