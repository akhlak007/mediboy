import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediboy/core/widgets/bottom_nav/mediboy_bottom_nav.dart';

void main() {
  testWidgets('the first bottom tab accepts taps across its full-width slot', (
    tester,
  ) async {
    int? tappedIndex;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: MediboyBottomNav(
            currentIndex: 1,
            onTap: (index) => tappedIndex = index,
          ),
        ),
      ),
    );

    final navRect = tester.getRect(find.byType(MediboyBottomNav));
    await tester.tapAt(Offset(navRect.left + 8, navRect.center.dy));
    await tester.pump();

    expect(tappedIndex, 0);
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('a different bottom tab shows the Mediboy transition loader', (
    tester,
  ) async {
    int? tappedIndex;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: MediboyBottomNav(
            currentIndex: 0,
            onTap: (index) => tappedIndex = index,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Cart'));
    await tester.pump();

    expect(tappedIndex, 1);
    expect(find.byKey(const Key('mediboy-navigation-loader')), findsOneWidget);
    final loaderImage = tester.widget<Image>(find.byType(Image));
    expect(loaderImage.image, isA<ResizeImage>());
    final resizedImage = loaderImage.image as ResizeImage;
    expect(resizedImage.width, isNotNull);
    expect(resizedImage.height, isNotNull);

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('mediboy-navigation-loader')), findsNothing);
  });

  testWidgets('the Orders tab never shows a numeric badge', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: MediboyBottomNav(
            currentIndex: 0,
            onTap: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Order'), findsOneWidget);
    expect(find.text('3'), findsNothing);
  });

  testWidgets('Cart tab shows dynamic cartBadge count when greater than zero', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: MediboyBottomNav(
            currentIndex: 4,
            cartBadge: 1,
            onTap: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsNothing);
  });
}
