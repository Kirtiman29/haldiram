import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haldiram/core/widgets/quantity_stepper.dart';
import 'package:haldiram/core/widgets/rating_badge.dart';
import 'package:haldiram/core/widgets/veg_badge.dart';

void main() {
  group('Haldiram UI Core Widgets Tests', () {
    testWidgets('VegBadge renders pure veg dot and border', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: VegBadge(size: 20),
          ),
        ),
      );

      expect(find.byType(VegBadge), findsOneWidget);
    });

    testWidgets('RatingBadge displays rating and star icon', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingBadge(rating: 4.8, reviewCount: 120),
          ),
        ),
      );

      expect(find.text('4.8'), findsOneWidget);
      expect(find.text('(120)'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    });

    testWidgets('QuantityStepper displays ADD button when quantity is 0', (WidgetTester tester) async {
      int count = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuantityStepper(
              quantity: count,
              onIncrement: () => count++,
              onDecrement: () {},
            ),
          ),
        ),
      );

      expect(find.text('ADD'), findsOneWidget);
      await tester.tap(find.text('ADD'));
      expect(count, 1);
    });

    testWidgets('QuantityStepper displays + and - when quantity > 0', (WidgetTester tester) async {
      int count = 3;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuantityStepper(
              quantity: count,
              onIncrement: () => count++,
              onDecrement: () => count--,
            ),
          ),
        ),
      );

      expect(find.text('3'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.byIcon(Icons.remove), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add));
      expect(count, 4);

      await tester.tap(find.byIcon(Icons.remove));
      expect(count, 3);
    });
  });
}
